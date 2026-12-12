import 'package:flutter/material.dart';

class AppListTile extends StatelessWidget {
  final Widget? leading, title, subTitle, trailing;
  final VoidCallback? onTap;
  const AppListTile({
    super.key,
    this.leading,
    this.title,
    this.subTitle,
    this.trailing,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) => ListTile(
    leading: leading,
    title: title,
    subtitle: subTitle,
    trailing: trailing,
    onTap: onTap,
    tileColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    shape: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
  );
}
