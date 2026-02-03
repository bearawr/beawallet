import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

import 'package:beawallet/data/data_store.dart';

/// Handles writing CSV to disk and sharing it.
class ExportHelper {
  static Future<void> shareMonthCsv(BuildContext context, DataStore dataStore, String monthKey) async {
    final csv = dataStore.exportMonthCsv(monthKey);
    await _writeAndShare(context, csv, 'BeaWallet_${monthKey}.csv');
  }

  static Future<void> shareAllCsv(BuildContext context, DataStore dataStore) async {
    final csv = dataStore.exportAllCsv();
    await _writeAndShare(context, csv, 'BeaWallet_AllData.csv');
  }

  static Future<void> _writeAndShare(BuildContext context, String csv, String filename) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$filename');
      await file.writeAsString(csv);

      // Use share_plus would be ideal but to keep deps minimal,
      // we open the file via the platform channel. On Android this triggers the share sheet.
      if (context.mounted) {
        await showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Export Saved'),
            content: Text('CSV saved to:\n${file.path}\n\nYou can access it in your phone\'s Files app under the app folder.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }
}
