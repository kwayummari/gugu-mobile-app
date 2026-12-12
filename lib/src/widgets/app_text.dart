import 'package:flutter/material.dart';

class AppText extends StatelessWidget {
  final String? txt;
  final TextAlign? align;
  final Color? color;
  final FontWeight? weight;
  final double size;
  final TextDecoration? textdecoration;
  final TextOverflow? overflow;
  final bool? softWrap;
  const AppText({
    super.key,
    required this.txt,
    this.color,
    this.align,
    this.weight,
    this.overflow,
    this.textdecoration,
    required this.size,
    this.softWrap,
  });
  @override
  Widget build(BuildContext context) => Text(
    txt ?? '',
    textAlign: align,
    softWrap: softWrap,
    overflow: overflow,
    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
      decoration: textdecoration,
      color: color,
      fontSize: size,
      fontWeight: weight,
    ),
  );
}
