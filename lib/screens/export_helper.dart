import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:beawallet/data/data_store.dart';

class ExportHelper {
  // ── platform channel to trigger Android share sheet ─────────────────────
  static const _shareChannel = MethodChannel('beawallet/share');

  static Future<void> shareMonthCsv(
      BuildContext context, DataStore dataStore, String monthKey) async {
    final csv = dataStore.exportMonthCsv(monthKey);
    await _writeAndShare(context, csv, 'BeaWallet_$monthKey.csv');
  }

  static Future<void> shareAllCsv(
      BuildContext context, DataStore dataStore) async {
    final csv = dataStore.exportAllCsv();
    await _writeAndShare(context, csv, 'BeaWallet_AllData.csv');
  }

  static Future<void> _writeAndShare(
      BuildContext context, String csv, String filename) async {
    try {
      // Write to the app's cache directory — always writable, no permission needed
      final cacheDir = await getTemporaryDirectory();
      final file = File('${cacheDir.path}/$filename');
      await file.writeAsString(csv);

      // Try the native share sheet first; fall back to a dialog with the path
      try {
        await _shareChannel.invokeMethod('shareFile', {
          'path': file.path,
          'mimeType': 'text/csv',
          'title': filename,
        });
      } on MissingPluginException {
        // No native channel wired up — show the path so user can find it
        if (context.mounted) _showSavedDialog(context, filename, file.path);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }

  static void _showSavedDialog(
      BuildContext context, String filename, String path) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title:
            const Text('Export Complete', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
            'CSV file saved.\n\nLocation: $path\n\nYou can open it in Excel or Google Sheets.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
