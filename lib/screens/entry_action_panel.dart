import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beawallet/data/data_store.dart';
import 'package:beawallet/data/models.dart';

class EntryActionPanel extends StatefulWidget {
  final DataStore dataStore;
  final ExpenseEntry entry;
  const EntryActionPanel(
      {super.key, required this.dataStore, required this.entry});
  @override
  State<EntryActionPanel> createState() => _EntryActionPanelState();
}

class _EntryActionPanelState extends State<EntryActionPanel> {
  bool _isEditing = false;

  late TextEditingController _costCtrl;
  late TextEditingController _itemCtrl;
  late TextEditingController _notesCtrl;
  late DateTime _editDate;

  @override
  void initState() {
    super.initState();
    _costCtrl =
        TextEditingController(text: widget.entry.cost.toStringAsFixed(2));
    _itemCtrl = TextEditingController(text: widget.entry.item);
    _notesCtrl = TextEditingController(text: widget.entry.notes);
    _editDate = widget.entry.date;
  }

  @override
  void dispose() {
    _costCtrl.dispose();
    _itemCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.35,
      minChildSize: 0.25,
      maxChildSize: 0.75,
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
            if (!_isEditing) _viewMode(theme) else _editMode(theme, ctx),
          ],
        ),
      ),
    );
  }

  // ─── View mode: info + Close / Edit / Delete ─────────────────────────────
  Widget _viewMode(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.entry.item,
            style:
                theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('₱${widget.entry.cost.toStringAsFixed(2)}',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            )),
        const SizedBox(height: 4),
        Text('Date: ${_fmtDate(widget.entry.date)}',
            style: theme.textTheme.bodyMedium),
        if (widget.entry.notes.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text('Notes: ${widget.entry.notes}',
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant)),
        ],
        if (widget.entry.labels.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Labels: ${widget.entry.labels.map((l) => '@$l').join(', ')}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.secondary)),
        ],
        const SizedBox(height: 24),

        // ── Close / Edit / Delete row ──────────────────────────────────
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondary,
                  foregroundColor: theme.colorScheme.onSecondary,
                ),
                onPressed: () => setState(() => _isEditing = true),
                child: const Text('Edit'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: () => _delete(),
                child: const Text('Delete'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─── Edit mode: fields + Save / Cancel ───────────────────────────────────
  Widget _editMode(ThemeData theme, BuildContext ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Edit Expense',
            style:
                theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),

        // Date
        InkWell(
          onTap: () => _pickDate(ctx),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outline),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Date: ${_fmtDate(_editDate)}',
                    style: theme.textTheme.bodyLarge),
                const Icon(Icons.calendar_today),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Cost
        TextField(
          controller: _costCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))
          ],
          decoration: InputDecoration(
            labelText: 'Cost',
            prefixText: '₱',
            border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(8))),
          ),
        ),
        const SizedBox(height: 12),

        // Item
        TextField(
          controller: _itemCtrl,
          decoration: const InputDecoration(
            labelText: 'Item',
            border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(8))),
          ),
        ),
        const SizedBox(height: 12),

        // Notes
        TextField(
          controller: _notesCtrl,
          decoration: const InputDecoration(
            labelText: 'Notes (@label)',
            border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(8))),
          ),
        ),
        const SizedBox(height: 20),

        // Save / Cancel
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                onPressed: () => _save(),
                child: const Text('Save'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                onPressed: () => setState(() => _isEditing = false),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─── Actions ──────────────────────────────────────────────────────────────
  Future<void> _delete() async {
    await widget.dataStore.deleteExpense(widget.entry);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _save() async {
    final cost = double.tryParse(_costCtrl.text);
    if (cost == null || _itemCtrl.text.trim().isEmpty) return;

    final updated = ExpenseEntry(
      id: widget.entry.id,
      date: _editDate,
      cost: cost,
      item: _itemCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
    );
    await widget.dataStore.updateExpense(widget.entry, updated);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickDate(BuildContext ctx) async {
    final mk = MonthKey.fromDate(widget.entry.date);
    final picked = await showDatePicker(
      context: ctx,
      initialDate: _editDate,
      firstDate: DateTime(mk.year, mk.month, 1),
      lastDate: DateTime(mk.year, mk.month + 1, 0),
    );
    if (picked != null && mounted) setState(() => _editDate = picked);
  }

  String _fmtDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
      'Nov', 'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}
