import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:beawallet/data/models.dart';

/// Handles all persistence via SharedPreferences (JSON-encoded).
class DataStore {
  // In-memory cache
  Map<String, List<ExpenseEntry>> _months = {};
  List<String> _labels = [];
  bool _loaded = false;

  // ─── LOAD / SAVE ────────────────────────────────────────
  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();

    // Load months
    final monthsJson = prefs.getString('bw_months');
    if (monthsJson != null) {
      final decoded = json.decode(monthsJson) as Map<String, dynamic>;
      _months = decoded.map(
        (key, value) => MapEntry(key, (value as List).map((e) => ExpenseEntry.fromJson(e)).toList()),
      );
    }

    // Load labels
    _labels = prefs.getStringList('bw_labels') ?? [];

    // If no months at all, create current month
    if (_months.isEmpty) {
      final now = DateTime.now();
      final mk = MonthKey.fromDate(now);
      _months[mk.key] = [];
      await _save();
    }

    _loaded = true;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _months.map(
      (key, entries) => MapEntry(key, entries.map((e) => e.toJson()).toList()),
    );
    await prefs.setString('bw_months', json.encode(encoded));
    await prefs.setStringList('bw_labels', _labels);
  }

  // ─── MONTHS ─────────────────────────────────────────────
  List<MonthKey> getSortedMonthKeys() {
    return _months.keys
        .map((k) => MonthKey.fromKey(k))
        .toList()
      ..sort((a, b) => b.compareTo(a)); // descending (latest first)
  }

  Future<void> addMonth(int year, int month) async {
    final mk = MonthKey(year, month);
    if (!_months.containsKey(mk.key)) {
      _months[mk.key] = [];
      await _save();
    }
  }

  bool hasMonth(String key) => _months.containsKey(key);

  // ─── EXPENSES ───────────────────────────────────────────
  List<ExpenseEntry> getEntriesForMonth(String key) {
    return (_months[key] ?? [])..sort((a, b) => a.date.compareTo(b.date));
  }

  List<ExpenseEntry> getFilteredEntries(String key, String? label) {
    final entries = getEntriesForMonth(key);
    if (label == null) return entries;
    return entries.where((e) => e.labels.contains(label)).toList();
  }

  double getTotalForMonth(String key) {
    return (_months[key] ?? []).fold(0.0, (sum, e) => sum + e.cost);
  }

  double getTotalForLabel(String key, String label) {
    return (_months[key] ?? [])
        .where((e) => e.labels.contains(label))
        .fold(0.0, (sum, e) => sum + e.cost);
  }

  Future<void> addExpense(ExpenseEntry entry) async {
    final key = entry.monthKey;
    _months.putIfAbsent(key, () => <ExpenseEntry>[]);
    _months[key]!.add(entry);
    await _save();
  }

  Future<void> updateExpense(ExpenseEntry oldEntry, ExpenseEntry newEntry) async {
    final oldKey = oldEntry.monthKey;
    final list = _months[oldKey];
    if (list == null) return;
    final idx = list.indexOfFirst((e) => e.id == oldEntry.id);
    if (idx < 0) return;

    list.removeAt(idx);
    final newKey = newEntry.monthKey;
    _months.putIfAbsent(newKey, () => <ExpenseEntry>[]);
    _months[newKey]!.add(newEntry);
    await _save();
  }

  Future<void> deleteExpense(ExpenseEntry entry) async {
    final key = entry.monthKey;
    _months[key]?.removeWhere((e) => e.id == entry.id);
    await _save();
  }

  // ─── LABELS ─────────────────────────────────────────────
  List<String> getAllLabels() {
    final dataLabels = _months.values
        .expand((entries) => entries)
        .expand((e) => e.labels)
        .toSet();
    return (_labels.toSet().union(dataLabels)).toList()..sort();
  }

  Future<void> addLabel(String label) async {
    final clean = label.trim().toLowerCase().replaceFirst('@', '');
    if (clean.isNotEmpty && !_labels.contains(clean)) {
      _labels.add(clean);
      await _save();
    }
  }

  Future<void> removeLabel(String label) async {
    _labels.remove(label);
    await _save();
  }

  // ─── EXPORT ─────────────────────────────────────────────
  String exportAllCsv() {
    final sb = StringBuffer();
    sb.writeLine('Month,Date,Cost,Item,Notes,Labels');
    for (final key in getSortedMonthKeys()) {
      final mk = key;
      final entries = getEntriesForMonth(key.key);
      for (final e in entries) {
        final dateStr = '${e.date.year}-${e.date.month.toString().padLeft(2,'0')}-${e.date.day.toString().padLeft(2,'0')}';
        sb.writeLine('\"${mk.displayString}\",\"$dateStr\",${e.cost},\"${_escapeCsv(e.item)}\",\"${_escapeCsv(e.notes)}\",\"${e.labels.join(';')}\"');
      }
    }
    return sb.toString();
  }

  String exportMonthCsv(String monthKey) {
    final sb = StringBuffer();
    sb.writeLine('Date,Cost,Item,Notes,Labels');
    final entries = getEntriesForMonth(monthKey);
    for (final e in entries) {
      final dateStr = '${e.date.year}-${e.date.month.toString().padLeft(2,'0')}-${e.date.day.toString().padLeft(2,'0')}';
      sb.writeLine('\"$dateStr\",${e.cost},\"${_escapeCsv(e.item)}\",\"${_escapeCsv(e.notes)}\",\"${e.labels.join(';')}\"');
    }
    return sb.toString();
  }

  String _escapeCsv(String value) => value.replaceAll('"', '""');
}

// Helper
extension _ListExt<T> on List<T> {
  int indexOfFirst(bool Function(T) predicate) {
    for (int i = 0; i < length; i++) {
      if (predicate(this[i])) return i;
    }
    return -1;
  }
}

extension _StringBufferExt on StringBuffer {
  void writeLine(String s) {
    write(s);
    write('\n');
  }
}
