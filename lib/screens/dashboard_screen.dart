import 'package:flutter/material.dart';
import 'package:beawallet/data/data_store.dart';
import 'package:beawallet/data/models.dart';
import 'package:beawallet/screens/expense_screen.dart';

class DashboardScreen extends StatefulWidget {
  final DataStore dataStore;
  const DashboardScreen({super.key, required this.dataStore});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await widget.dataStore.ensureLoaded();
    if (mounted) setState(() => _loaded = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());

    final months = widget.dataStore.getSortedMonthKeys();
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.medium(
            title: Text("Dashboard",
                style: theme.textTheme.headlineMedium
                    ?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
            floating: true,
            pinned: true,
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16.0),
            sliver: SliverList.separated(
              itemCount: months.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final mk = months[index];
                final total = widget.dataStore.getTotalForMonth(mk.key);
                final entryCount = widget.dataStore.getEntriesForMonth(mk.key).length;

                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _openMonth(mk.key),
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(mk.displayString,
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                              Text('$entryCount expense${entryCount != 1 ? 's' : ''}',
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                            ],
                          ),
                          Text('₱${total.toStringAsFixed(2)}',
                              style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add Month'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _showAddMonthDialog(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openMonth(String key) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ExpenseScreen(dataStore: widget.dataStore, monthKey: key)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _showAddMonthDialog() async {
    await showDialog(context: context, builder: (_) => AddMonthDialog(dataStore: widget.dataStore));
    if (mounted) setState(() {});
  }
}

// ─── Add Month Dialog ────────────────────────────────────────────────────────
class AddMonthDialog extends StatefulWidget {
  final DataStore dataStore;
  const AddMonthDialog({super.key, required this.dataStore});
  @override
  State<AddMonthDialog> createState() => _AddMonthDialogState();
}

class _AddMonthDialogState extends State<AddMonthDialog> {
  static const _monthNames = ['January','February','March','April','May','June',
      'July','August','September','October','November','December'];

  int _selectedMonth = 0;
  late int _selectedYear;

  @override
  void initState() {
    super.initState();
    _selectedYear = DateTime.now().year;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Month', style: TextStyle(fontWeight: FontWeight.bold)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Month', style: TextStyle(fontSize: 12, color: Colors.grey)),
          DropdownButton<int>(
            isExpanded: true,
            value: _selectedMonth,
            items: _monthNames.mapIndexed((i, m) => DropdownMenuItem(value: i, child: Text(m))).toList(),
            onChanged: (v) => setState(() => _selectedMonth = v!),
          ),
          const SizedBox(height: 12),
          const Text('Year', style: TextStyle(fontSize: 12, color: Colors.grey)),
          DropdownButton<int>(
            isExpanded: true,
            value: _selectedYear,
            items: List.generate(6, (i) => DateTime.now().year - i)
                .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                .toList(),
            onChanged: (v) => setState(() => _selectedYear = v!),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () async {
            await widget.dataStore.addMonth(_selectedYear, _selectedMonth + 1);
            if (mounted) Navigator.pop(context);
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

// ─── Utility ─────────────────────────────────────────────────────────────────
extension IterableMapIndexed<T> on Iterable<T> {
  Iterable<R> mapIndexed<R>(R Function(int index, T element) f) {
    var i = 0;
    return map((e) => f(i++, e));
  }
}
