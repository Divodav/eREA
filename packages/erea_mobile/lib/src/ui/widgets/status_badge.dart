import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

import '../../domain.dart';
import '../helpers.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return ReaBadge.status(status, customLabel: tr(statusName(status)));
  }
}
