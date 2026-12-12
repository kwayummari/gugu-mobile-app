import 'package:flutter/material.dart';
import 'app_card.dart';

class AppDetailColumn {
  final String header;
  final dynamic value;
  AppDetailColumn({required this.header, required this.value});
}

class AppDetailCard extends StatelessWidget {
  final String title;
  final String? subTitle;
  final Map<String, dynamic>? data;
  final List<AppDetailColumn> columns;
  final double? elevation;
  final Widget Function(Map<String, dynamic>? row)? actionBuilder;
  const AppDetailCard({
    super.key,
    required this.data,
    required this.columns,
    this.actionBuilder,
    required this.title,
    this.subTitle,
    this.elevation,
  });
  @override
  Widget build(BuildContext context) => AppCard(
    elevation: elevation,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        if (subTitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subTitle!,
              style: const TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
        const Divider(height: 24),
        if (data == null)
          const Text('No information available.')
        else
          for (final column in columns)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      column.header,
                      style: const TextStyle(color: Color(0xFF6B7280)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      column.value?.toString() ?? '—',
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
        if (actionBuilder != null) actionBuilder!(data),
      ],
    ),
  );
}
