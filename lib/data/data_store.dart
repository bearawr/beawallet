import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:beawallet/data/models.dart';

class DataStore {
  final Map<String, List<ExpenseEntry>> _months = {};
  final List<String> _labels = [];
  bool _loaded = false;

  // ─── LOAD / SAVE ──────────────────────────────────────────────────────────
  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();

    final monthsJson = prefs.getString('bw_months');
    if (monthsJson != null) {
      final decoded = json.decode(monthsJson) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final list = entry.value as List<dynamic>;
        _months[entry.key] =
            list.map((e) => ExpenseEntry.fromJson(e as Map<String, dynamic>)).toList();
      }
    }

    final savedLabels = prefs.getStringList('bw_labels');
    if (savedLabels != null) {
      _labels.addAll(savedLabels);
    }

    // Auto-create current month if empty
    if (_months.isEmpty) {
      final mk = MonthKey.fromDate(DateTime.now());
      _months[mk.key] = [];
      await _save();
    }

    _loaded = true;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> encoded = {};
    for (final entry in _months.entries) {
      encoded[entry.key] = entry.value.map((e) => e.toJson()).toList();
    }
    await prefs.setString('bw_months', json.encode(encoded));
    await prefs.setStringList('bw_labels', _labels);
  }

  // ─── MONTHS ───────────────────────────────────────────────────────────────
  List<MonthKey> getSortedMonthKeys() {
    final keys = _months.keys.map((k) => MonthKey.fromKey(k)).toList();
    keys.sort((a, b) => b.compareTo(a));
    return keys;
  }

  Future<void> addMonth(int year, int month) async {
    final mk = MonthKey(year, month);
    if (!_months.containsKey(mk.key)) {
      _months[mk.key] = [];
      await _save();
    }
  }

  Future<void> deleteMonth(String key) async {
    _months.remove(key);
    await _save();
  }

  // ─── EXPENSES ─────────────────────────────────────────────────────────────
  List<ExpenseEntry> getEntriesForMonth(String key) {
    final list = _months[key] ?? [];
    final sorted = List<ExpenseEntry>.from(list);
    sorted.sort((a, b) => a.date.compareTo(b.date));
    return sorted;
  }

  List<ExpenseEntry> getFilteredEntries(String key, String? label) {
    final entries = getEntriesForMonth(key);
    if (label == null) return entries;
    return entries.where((e) => e.labels.contains(label)).toList();
  }

  double getTotalForMonth(String key) {
    return (_months[key] ?? []).fold<double>(0.0, (sum, e) => sum + e.cost);
  }

  double getTotalForLabel(String key, String label) {
    return (_months[key] ?? [])
        .where((e) => e.labels.contains(label))
        .fold<double>(0.0, (sum, e) => sum + e.cost);
  }

  Future<void> addExpense(ExpenseEntry entry) async {
    final key = entry.monthKey;
    if (!_months.containsKey(key)) {
      _months[key] = [];
    }
    _months[key]!.add(entry);
    await _save();
  }

  Future<void> updateExpense(ExpenseEntry oldEntry, ExpenseEntry newEntry) async {
    final oldKey = oldEntry.monthKey;
    final list = _months[oldKey];
    if (list == null) return;

    final idx = list.indexWhere((e) => e.id == oldEntry.id);
    if (idx < 0) return;
    list.removeAt(idx);

    final newKey = newEntry.monthKey;
    if (!_months.containsKey(newKey)) {
      _months[newKey] = [];
    }
    _months[newKey]!.add(newEntry);
    await _save();
  }

  Future<void> deleteExpense(ExpenseEntry entry) async {
    final key = entry.monthKey;
    _months[key]?.removeWhere((e) => e.id == entry.id);
    await _save();
  }

  // ─── WEEKLY TOTALS ────────────────────────────────────────────────────────
  /// Returns [Week1, Week2, Week3, Week4] totals.
  /// Week 1 = days 1-7, Week 2 = 8-14, Week 3 = 15-21, Week 4 = 22-end.
  List<double> getWeeklyTotals(String key) {
    final entries = _months[key] ?? [];
    final totals = [0.0, 0.0, 0.0, 0.0];
    for (final e in entries) {
      final d = e.date.day;
      if (d <= 7) totals[0] += e.cost;
      else if (d <= 14) totals[1] += e.cost;
      else if (d <= 21) totals[2] += e.cost;
      else totals[3] += e.cost;
    }
    return totals;
  }

  // ─── LABELS ───────────────────────────────────────────────────────────────
  List<String> getAllLabels() {
    final fromData = <String>{};
    for (final entries in _months.values) {
      for (final e in entries) {
        fromData.addAll(e.labels);
      }
    }
    final combined = fromData.union(_labels.toSet()).toList();
    combined.sort();
    return combined;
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

  // ─── CSV EXPORT ───────────────────────────────────────────────────────────
  String exportMonthCsv(String monthKey) {
    final sb = StringBuffer();
    sb.write('Date,Cost,Item,Notes,Labels\n');
    for (final e in getEntriesForMonth(monthKey)) {
      final dateStr =
          '${e.date.year}-${e.date.month.toString().padLeft(2, '0')}-${e.date.day.toString().padLeft(2, '0')}';
      sb.write(
          '"$dateStr",${e.cost},"${_csv(e.item)}","${_csv(e.notes)}","${e.labels.join(';')}"\n');
    }
    return sb.toString();
  }

  String exportAllCsv() {
    final sb = StringBuffer();
    sb.write('Month,Date,Cost,Item,Notes,Labels\n');
    for (final mk in getSortedMonthKeys()) {
      for (final e in getEntriesForMonth(mk.key)) {
        final dateStr =
            '${e.date.year}-${e.date.month.toString().padLeft(2, '0')}-${e.date.day.toString().padLeft(2, '0')}';
        sb.write(
            '"${mk.displayString}","$dateStr",${e.cost},"${_csv(e.item)}","${_csv(e.notes)}","${e.labels.join(';')}"\n');
      }
    }
    return sb.toString();
  }

  String _csv(String v) => v.replaceAll('"', '""');
}
