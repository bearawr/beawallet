import 'package:flutter/material.dart';
import 'package:beawallet/data/data_store.dart';
import 'package:beawallet/data/models.dart';

class CalendarView extends StatelessWidget {
  final DataStore dataStore;
  final String monthKey;
  const CalendarView(
      {super.key, required this.dataStore, required this.monthKey});

  @override
  Widget build(BuildContext context) {
    final mk = MonthKey.fromKey(monthKey);
    final entries = dataStore.getEntriesForMonth(monthKey);
    final theme = Theme.of(context);

    // Daily totals map
    final Map<int, double> dailyTotals = {};
    for (final e in entries) {
      dailyTotals[e.date.day] = (dailyTotals[e.date.day] ?? 0.0) + e.cost;
    }

    // Sunday=0 offset. Dart: Monday=1 ... Sunday=7
    final firstDay = DateTime(mk.year, mk.month, 1);
    final startOffset = firstDay.weekday == 7 ? 0 : firstDay.weekday;
    final totalDays = DateTime(mk.year, mk.month + 1, 0).day;
    // Total cells = enough rows to fit all days
    final totalCells = ((startOffset + totalDays + 6) / 7).toInt() * 7;

    const dayHeaders = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text('Calendar',
                style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant)),
          ),
          // Day-of-week header row
          Row(
            children: dayHeaders
                .map((d) => Expanded(
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(d,
                            style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontSize: 13)),
                      ),
                    ))
                .toList(),
          ),
          // Calendar grid
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
            childAspectRatio: 2.4,
            children: List.generate(totalCells, (idx) {
              final day = idx - startOffset + 1;
              if (day < 1 || day > totalDays) return const SizedBox();

              final total = dailyTotals[day];
              return Container(
                decoration: BoxDecoration(
                  color: total != null
                      ? theme.colorScheme.surfaceVariant
                      : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                      color: theme.colorScheme.outline.withOpacity(0.15)),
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
                              color: theme.colorScheme.onSurfaceVariant
                                  .withOpacity(0.6),
                            )),
                      ),
                    ),
                    // Sum — bottom center, green
                    if (total != null)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text('₱${total.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.primary,
                              )),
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
