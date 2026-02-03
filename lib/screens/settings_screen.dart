import 'package:flutter/material.dart';
import 'package:beawallet/data/data_store.dart';
import 'package:beawallet/screens/export_helper.dart';

class SettingsScreen extends StatefulWidget {
  final DataStore dataStore;
  const SettingsScreen({super.key, required this.dataStore});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _labelCtrl = TextEditingController();

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labels = widget.dataStore.getAllLabels();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.medium(
            title: Text(
              'Settings',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            pinned: true,
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Manage Labels ──────────────────────────────────────
                  Text('Manage Labels',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    'Labels are created automatically with @name in Notes. '
                    'You can also add them here.',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),

                  // Add label row
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _labelCtrl,
                          decoration: InputDecoration(
                            labelText: 'New Label',
                            prefixText: '@',
                            border: const OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(8))),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (_labelCtrl.text.trim().isNotEmpty) {
                            widget.dataStore.addLabel(_labelCtrl.text);
                            _labelCtrl.clear();
                            setState(() {});
                          }
                        },
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Label list
                  if (labels.isEmpty)
                    Text(
                      'No labels yet. Use @labelname in Notes when adding expenses.',
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant),
                    )
                  else
                    ...labels.map((label) => Column(
                          children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text('@$label',
                                  style: theme.textTheme.bodyLarge),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                color: theme.colorScheme.error,
                                onPressed: () {
                                  widget.dataStore.removeLabel(label);
                                  setState(() {});
                                },
                              ),
                            ),
                            const Divider(),
                          ],
                        )),

                  const SizedBox(height: 24),

                  // ── Data Export ─────────────────────────────────────────
                  const Divider(),
                  const SizedBox(height: 12),
                  Text('Data Export',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: () =>
                          ExportHelper.shareAllCsv(context, widget.dataStore),
                      child: const Text('Export All Data (CSV)'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'CSV files open directly in Excel or Google Sheets.',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
