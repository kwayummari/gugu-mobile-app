import 'package:flutter/material.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final Color color;
  final double? elevation;
  final double border;
  final EdgeInsetsGeometry padding, margin;
  final VoidCallback? onTap;
  final bool selected;
  final String? semanticLabel;
  const AppCard({
    super.key,
    required this.child,
    this.elevation,
    this.color = Colors.white,
    this.border = 14,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.selected = false,
    this.semanticLabel,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: selected,
    label: semanticLabel,
    child: Card(
      color: color,
      surfaceTintColor: Colors.transparent,
      margin: margin,
      elevation: elevation ?? 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(border),
        side: BorderSide(
          color:
              selected
                  ? Theme.of(context).colorScheme.primary
                  : const Color(0xFFE5E7EB),
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}
