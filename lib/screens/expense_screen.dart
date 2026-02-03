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
  const ExpenseScreen({super.key, required this.dataStore, required this.monthKey});
  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  String? _selectedLabel;
  bool _hasPendingEntries = false;

  MonthKey get _mk => MonthKey.fromKey(widget.monthKey);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allLabels = widget.dataStore.getAllLabels();
    final entries = widget.dataStore.getFilteredEntries(widget.monthKey, _selectedLabel);
    final totalAll = widget.dataStore.getTotalForMonth(widget.monthKey);
    final totalFiltered = _selectedLabel != null
        ? widget.dataStore.getTotalForLabel(widget.monthKey, _selectedLabel!)
        : totalAll;

    return WillPopScope(
      onWillPop: () async {
        if (_hasPendingEntries) {
          final discard = await _showDiscardDialog();
          return discard ?? false;
        }
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_mk.displayString,
              style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () => ExportHelper.shareMonthCsv(context, widget.dataStore, widget.monthKey),
            ),
          ],
        ),
        body: ListView(
          children: [
            // ── Label filter chips ────────────────────────────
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
                        onSelected: (_) => setState(() => _selectedLabel = null),
                      ),
                      ...allLabels.map((label) => Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: FilterChip(
                              label: Text('@$label'),
                              selected: _selectedLabel == label,
                              onSelected: (_) => setState(() => _selectedLabel = (_selectedLabel == label) ? null : label),
                            ),
                          )),
                    ],
                  ),
                ),
              ),

            // ── Total Spendings card ──────────────────────────
            Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      _selectedLabel != null ? 'Total (@$_selectedLabel)' : 'Total Spendings',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onPrimary.withOpacity(0.75)),
                    ),
                    Text(
                      '₱${totalFiltered.toStringAsFixed(2)}',
                      style: theme.textTheme.displaySmall?.copyWith(color: theme.colorScheme.onPrimary, fontWeight: FontWeight.bold),
                    ),
                    if (_selectedLabel != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Grand Total: ₱${totalAll.toStringAsFixed(2)}',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onPrimary.withOpacity(0.55)),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ── Calendar view ─────────────────────────────────
            CalendarView(dataStore: widget.dataStore, monthKey: widget.monthKey),

            // ── Add Expense button ────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add Expense', style: TextStyle(fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _openAddSheet(),
                ),
              ),
            ),

            // ── Expense list (lines, grouped by date) ────────
            ..._buildExpenseList(entries, theme),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildExpenseList(List<ExpenseEntry> entries, ThemeData theme) {
    final grouped = <DateTime, List<ExpenseEntry>>{};
    for (final e in entries) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      grouped.putIfAbsent(day, () => []).add(e);
    }
    final sortedDays = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    final widgets = <Widget>[];
    for (final day in sortedDays) {
      // Date header
      widgets.add(Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: Text(
          _formatDate(day),
          style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600, color: theme.colorScheme.onSurfaceVariant),
        ),
      ));

      final dayEntries = grouped[day]!;
      for (final entry in dayEntries) {
        widgets.add(_ExpenseRow(entry: entry, onTap: () => _openEntryPanel(entry)));
        widgets.add(const Divider(height: 1, indent: 16, endIndent: 16));
      }
    }
    return widgets;
  }

  String _formatDate(DateTime d) {
    const days = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }

  Future<void> _openAddSheet() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddExpenseSheet(dataStore: widget.dataStore, monthKey: widget.monthKey),
    );
    if (added == true && mounted) setState(() {});
  }

  Future<void> _openEntryPanel(ExpenseEntry entry) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => EntryActionPanel(dataStore: widget.dataStore, entry: entry),
    );
    if (mounted) setState(() {});
  }

  Future<bool?> _showDiscardDialog() async {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Unsaved Changes', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('You have unsaved items. Would you like to discard them?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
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
                  Text(entry.item, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                  if (entry.notes.isNotEmpty)
                    Text(entry.notes, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  if (entry.labels.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Wrap(
                        spacing: 4,
                        children: entry.labels
                            .map((l) => Chip(
                                  label: Text('@$l', style: TextStyle(fontSize: 11, color: theme.colorScheme.secondary)),
                                  backgroundColor: theme.colorScheme.secondary.withOpacity(0.12),
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                ))
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),
            Text('₱${entry.cost.toStringAsFixed(2)}',
                style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: theme.colorScheme.primary)),
          ],
        ),
      ),
    );
  }
}
