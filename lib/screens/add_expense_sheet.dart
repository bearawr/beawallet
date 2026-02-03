import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beawallet/data/data_store.dart';
import 'package:beawallet/data/models.dart';

class AddExpenseSheet extends StatefulWidget {
  final DataStore dataStore;
  final String monthKey;
  const AddExpenseSheet(
      {super.key, required this.dataStore, required this.monthKey});
  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  late MonthKey _mk;
  late DateTime _selectedDate;

  final _costCtrl = TextEditingController();
  final _itemCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  // Queued items for bulk add
  final List<Map<String, dynamic>> _pending = [];

  @override
  void initState() {
    super.initState();
    _mk = MonthKey.fromKey(widget.monthKey);
    final now = DateTime.now();
    // Default to today if within the month, otherwise 1st of the month
    if (now.year == _mk.year && now.month == _mk.month) {
      _selectedDate = now;
    } else {
      _selectedDate = DateTime(_mk.year, _mk.month, 1);
    }
  }

  @override
  void dispose() {
    _costCtrl.dispose();
    _itemCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  bool get _currentValid {
    final cost = double.tryParse(_costCtrl.text);
    return cost != null && cost > 0 && _itemCtrl.text.trim().isNotEmpty;
  }

  int get _totalCount => _pending.length + (_currentValid ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (ctx, scrollController) => Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(20),
          children: [
            // Handle
            Align(
              alignment: Alignment.center,
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color:
                        theme.colorScheme.onSurfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 12),

            Text('Add Expense',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),

            // ── Date picker ──────────────────────────────────────────────
            InkWell(
              onTap: () => _pickDate(ctx),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outline),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Date: ${_formatDate(_selectedDate)}',
                        style: theme.textTheme.bodyLarge),
                    const Icon(Icons.calendar_today),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Cost (BEFORE item) ───────────────────────────────────────
            TextField(
              controller: _costCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))
              ],
              decoration: InputDecoration(
                labelText: 'Cost',
                prefixText: '₱',
                border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(8))),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // ── Item ─────────────────────────────────────────────────────
            TextField(
              controller: _itemCtrl,
              decoration: const InputDecoration(
                labelText: 'Item',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(8))),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // ── Notes ────────────────────────────────────────────────────
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Notes (use @label for tags)',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(8))),
              ),
            ),
            const SizedBox(height: 16),

            // ── "Add to List" (for bulk) ─────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add to List'),
                style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8))),
                onPressed: _currentValid ? _addToQueue : null,
              ),
            ),

            // ── Queued items preview ─────────────────────────────────────
            if (_pending.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(),
              Text('Items to save (${_pending.length}):',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              ..._pending.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                            '${item["item"]}'
                            '${(item["notes"] as String).isNotEmpty ? ' — ${item["notes"]}' : ''}',
                            style: theme.textTheme.bodySmall),
                        Text('₱${(item["cost"] as double).toStringAsFixed(2)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            )),
                      ],
                    ),
                  )),
            ],

            const SizedBox(height: 16),

            // ── Save All ─────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                onPressed: _totalCount > 0 ? _saveAll : null,
                child: Text('Save All ($_totalCount)',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),

            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addToQueue() {
    _pending.add({
      'cost': double.parse(_costCtrl.text),
      'item': _itemCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
    });
    _costCtrl.clear();
    _itemCtrl.clear();
    _notesCtrl.clear();
    setState(() {});
  }

  Future<void> _saveAll() async {
    if (_currentValid) _addToQueue();

    for (final item in _pending) {
      await widget.dataStore.addExpense(ExpenseEntry(
        date: _selectedDate,
        cost: item['cost'] as double,
        item: item['item'] as String,
        notes: item['notes'] as String,
      ));
    }
    _pending.clear();
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _pickDate(BuildContext ctx) async {
    final picked = await showDatePicker(
      context: ctx,
      initialDate: _selectedDate,
      firstDate: DateTime(_mk.year, _mk.month, 1),
      lastDate: DateTime(_mk.year, _mk.month + 1, 0),
    );
    if (picked != null && mounted) setState(() => _selectedDate = picked);
  }

  String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
      'Nov', 'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}
