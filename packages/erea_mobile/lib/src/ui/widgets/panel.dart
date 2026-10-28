import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

class Panel extends StatelessWidget {
  final Widget child;
  final Color? color;
  final VoidCallback? onTap;

  const Panel({super.key, required this.child, this.color, this.onTap});

  @override
  Widget build(BuildContext context) => ReaCard(
    backgroundColor: color,
    onTap: onTap,
    child: child,
  );
}
