import 'package:flutter/material.dart';
import 'package:beawallet/data/data_store.dart';
import 'package:beawallet/data/models.dart';

class CalendarView extends StatelessWidget {
  final DataStore dataStore;
  final String monthKey;
  const CalendarView({super.key, required this.dataStore, required this.monthKey});

  @override
  Widget build(BuildContext context) {
    final mk = MonthKey.fromKey(monthKey);
    final entries = dataStore.getEntriesForMonth(monthKey);
    final theme = Theme.of(context);

    // Precompute daily totals
    final dailyTotals = <int, double>{};
    for (final e in entries) {
      dailyTotals[e.date.day] = (dailyTotals[e.date.day] ?? 0.0) + e.cost;
    }

    // First day of month: what weekday is it? (Monday=1 ... Sunday=7 in Dart)
    final firstDay = DateTime(mk.year, mk.month, 1);
    // We want Sunday=0 offset for our Sun-Sat grid
    final startOffset = firstDay.weekday == 7 ? 0 : firstDay.weekday; // Sunday=7 in Dart -> 0 for us
    final totalDays = DateTime(mk.year, mk.month + 1, 0).day; // last day of month

    const dayHeaders = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text('Calendar',
                style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600, color: theme.colorScheme.onSurfaceVariant)),
          ),

          // Day-of-week headers
          Row(
            children: dayHeaders
                .map((d) => Expanded(
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(d,
                            style: theme.textTheme.labelSmall
                                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ),
                    ))
                .toList(),
          ),

          // Grid
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
            childAspectRatio: 1.1,
            children: List.generate(((startOffset + totalDays + 6) / 7).toInt() * 7, (idx) {
              final day = idx - startOffset + 1;
              if (day < 1 || day > totalDays) return const SizedBox(); // empty cell

              final total = dailyTotals[day];
              return Container(
                decoration: BoxDecoration(
                  color: total != null
                      ? theme.colorScheme.surfaceVariant
                      : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: theme.colorScheme.outline.withOpacity(0.15)),
                ),
                child: Stack(
                  children: [
                    // Date number — upper right, grey, small
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 3, top: 2),
                        child: Text('$day',
                            style: TextStyle(
                                fontSize: 10,
                                color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6))),
                      ),
                    ),
                    // Daily sum — bottom center, green
                    if (total != null)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text('₱${total.toStringAsFixed(0)}',
                              style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary)),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
