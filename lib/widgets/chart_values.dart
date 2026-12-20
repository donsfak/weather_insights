import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

/// A keyboard- and screen-reader-accessible alternative to dragging on a chart.
class ChartValues extends StatelessWidget {
  final List<(String, String)> rows;
  final bool onDark;
  const ChartValues({super.key, required this.rows, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final color = onDark
        ? Colors.white
        : Theme.of(context).colorScheme.onSurface;
    return Material(
      type: MaterialType.transparency,
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        textColor: color,
        collapsedTextColor: color,
        iconColor: color,
        collapsedIconColor: color,
        title: Text(
          AppLocalizations.of(context)!.chartValues,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (label, value) in rows)
            Semantics(
              container: true,
              excludeSemantics: true,
              label: '$label, $value',
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: DefaultTextStyle(
                  style: TextStyle(color: color, fontSize: 14),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    children: [
                      Text(label),
                      Text(
                        value,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
