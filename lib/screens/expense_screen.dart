import 'package:flutter/material.dart';
import 'package:beawallet/data/data_store.dart';
import 'package:beawallet/data/models.dart';
import 'package:beawallet/screens/add_expense_sheet.dart';
import 'package:beawallet/screens/calendar_view.dart';
import 'package:beawallet/screens/entry_action_panel.dart';
import 'package:beawallet/screens/export_helper.dart';

class ExpenseScreen extends StatefulWidget {
  final DataStore dataStore;
  final String monthKey;
  const ExpenseScreen(
      {super.key, required this.dataStore, required this.monthKey});
  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  String? _selectedLabel;

  MonthKey get _mk => MonthKey.fromKey(widget.monthKey);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allLabels = widget.dataStore.getAllLabels();
    final entries =
        widget.dataStore.getFilteredEntries(widget.monthKey, _selectedLabel);
    final totalAll = widget.dataStore.getTotalForMonth(widget.monthKey);
    final totalFiltered = _selectedLabel != null
        ? widget.dataStore.getTotalForLabel(widget.monthKey, _selectedLabel!)
        : totalAll;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _mk.displayString,
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => ExportHelper.shareMonthCsv(
                context, widget.dataStore, widget.monthKey),
          ),
        ],
      ),
      body: ListView(
        children: [
          // ── Label filter chips ──────────────────────────────────────────
          if (allLabels.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: _selectedLabel == null,
                      onSelected: (_) =>
                          setState(() => _selectedLabel = null),
                    ),
                    ...allLabels.map((label) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: FilterChip(
                            label: Text('@$label'),
                            selected: _selectedLabel == label,
                            onSelected: (_) => setState(() {
                              _selectedLabel =
                                  (_selectedLabel == label) ? null : label;
                            }),
                          ),
                        )),
                  ],
                ),
              ),
            ),

          // ── Total Spendings card (weekly left + total right) ──────────
          Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // ── Weekly column (left) ──────────────────────────────
                  _WeeklyColumn(
                      dataStore: widget.dataStore,
                      monthKey: widget.monthKey,
                      theme: theme),
                  const SizedBox(width: 12),
                  // thin vertical divider
                  Container(
                    width: 1,
                    height: 72,
                    color: theme.colorScheme.onPrimary.withOpacity(0.25),
                  ),
                  const SizedBox(width: 12),
                  // ── Total (right, expands) ────────────────────────────
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          _selectedLabel != null
                              ? 'Total (@$_selectedLabel)'
                              : 'Total Spendings',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onPrimary
                                  .withOpacity(0.75)),
                        ),
                        Text(
                          '₱${totalFiltered.toStringAsFixed(2)}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_selectedLabel != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            'Grand: ₱${totalAll.toStringAsFixed(2)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimary
                                    .withOpacity(0.55)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Calendar ────────────────────────────────────────────────────
          CalendarView(
              dataStore: widget.dataStore, monthKey: widget.monthKey),

          // ── Add Expense button ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add Expense',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _openAddSheet(),
              ),
            ),
          ),

          // ── Expense list (lines, grouped by date) ──────────────────────
          ..._buildExpenseList(entries, theme),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  List<Widget> _buildExpenseList(List<ExpenseEntry> entries, ThemeData theme) {
    // Group by date
    final Map<DateTime, List<ExpenseEntry>> grouped = {};
    for (final e in entries) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      if (!grouped.containsKey(day)) grouped[day] = [];
      grouped[day]!.add(e);
    }
    final sortedDays = grouped.keys.toList();
    sortedDays.sort((a, b) => b.compareTo(a)); // newest first

    final widgets = <Widget>[];
    for (int di = 0; di < sortedDays.length; di++) {
      final day = sortedDays[di];
      // Extra blank space before every date header (skip first one)
      if (di > 0) widgets.add(const SizedBox(height: 14));

      // Date header with subtle highlight
      widgets.add(Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
          borderRadius: BorderRadius.circular(6),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          _formatDateHeader(day),
          style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant),
        ),
      ));
      // Divider right under the date header
      widgets.add(const Divider(height: 8, indent: 12, endIndent: 12));

      final dayEntries = grouped[day]!;
      for (int i = 0; i < dayEntries.length; i++) {
        final entry = dayEntries[i];
        widgets.add(_ExpenseRow(
          entry: entry,
          onTap: () => _openEntryPanel(entry),
        ));
        // Divider after every row
        widgets.add(const Divider(height: 1, indent: 16, endIndent: 16));
      }
    }
    return widgets;
  }

  String _formatDateHeader(DateTime d) {
    const days = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
      'Sunday'
    ];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
      'Nov', 'Dec'
    ];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }

  Future<void> _openAddSheet() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddExpenseSheet(
          dataStore: widget.dataStore, monthKey: widget.monthKey),
    );
    if (added == true && mounted) setState(() {});
  }

  Future<void> _openEntryPanel(ExpenseEntry entry) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          EntryActionPanel(dataStore: widget.dataStore, entry: entry),
    );
    if (mounted) setState(() {});
  }
}

// ─── Single Expense Row ──────────────────────────────────────────────────────
class _ExpenseRow extends StatelessWidget {
  final ExpenseEntry entry;
  final VoidCallback onTap;
  const _ExpenseRow({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.item,
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  if (entry.notes.isNotEmpty)
                    Text(entry.notes,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            Text(
              '₱${entry.cost.toStringAsFixed(2)}',
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Weekly Column (left side of the totals card) ───────────────────────────
class _WeeklyColumn extends StatelessWidget {
  final DataStore dataStore;
  final String monthKey;
  final ThemeData theme;
  const _WeeklyColumn(
      {required this.dataStore,
      required this.monthKey,
      required this.theme});

  @override
  Widget build(BuildContext context) {
    final weeks = dataStore.getWeeklyTotals(monthKey);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(4, (i) {
        return Padding(
          padding: EdgeInsets.only(bottom: i < 3 ? 3 : 0),
          child: Row(
            children: [
              Text(
                'Wk${i + 1}',
                style: TextStyle(
                  fontSize: 11,
                  color: theme.colorScheme.onPrimary.withOpacity(0.6),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '₱${weeks[i].toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onPrimary.withOpacity(0.9),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
