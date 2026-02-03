class ExpenseEntry {
  final String id;
  final DateTime date;
  final double cost;
  final String item;
  final String notes;
  final List<String> labels;

  ExpenseEntry({
    String? id,
    required DateTime date,
    required double cost,
    required String item,
    String notes = '',
  })  : this.id = id ?? '${DateTime.now().microsecondsSinceEpoch}_${(1000 * (DateTime.now().microsecond / 1000000)).toInt()}',
        this.date = date,
        this.cost = cost,
        this.item = item,
        this.notes = notes,
        this.labels = extractLabels(notes);

  static List<String> extractLabels(String notes) {
    final regex = RegExp(r'@(\w+)');
    return regex.allMatches(notes).map((m) => m.group(1)!.toLowerCase()).toList();
  }

  String get monthKey => '${date.year}-${date.month.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'cost': cost,
        'item': item,
        'notes': notes,
      };

  factory ExpenseEntry.fromJson(Map<String, dynamic> json) => ExpenseEntry(
        id: json['id'],
        date: DateTime.parse(json['date']),
        cost: json['cost'],
        item: json['item'],
        notes: json['notes'] ?? '',
      );
}

class MonthKey {
  final int year;
  final int month;

  MonthKey(this.year, this.month);

  String get key => '${year}-${month.toString().padLeft(2, '0')}';

  String get displayString {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[month - 1]} $year';
  }

  static MonthKey fromKey(String key) {
    final parts = key.split('-');
    return MonthKey(int.parse(parts[0]), int.parse(parts[1]));
  }

  static MonthKey fromDate(DateTime date) => MonthKey(date.year, date.month);

  bool operator ==(Object other) => other is MonthKey && year == other.year && month == other.month;
  @override
  int get hashCode => Object.hash(year, month);

  int compareTo(MonthKey other) {
    if (year != other.year) return year.compareTo(other.year);
    return month.compareTo(other.month);
  }
}
