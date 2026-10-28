import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:erea_ui/erea_ui.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../helpers.dart';

class ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;
  final bool secondary;

  const ActionButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.leading,
    this.secondary = false,
  });

  @override
  Widget build(BuildContext context) => BlocBuilder<AppController, AppState>(
    builder: (context, state) {
      return ReaButton(
        label: tr(label),
        onPressed: onPressed,
        icon: icon,
        leading: leading,
        isSecondary: secondary,
        isLoading: state.busy,
      );
    },
  );
}
