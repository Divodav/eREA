import 'dart:async';

import 'package:flutter/material.dart';

class Countdown extends StatefulWidget {
  final String expires;
  final TextStyle? style;
  const Countdown(this.expires, {super.key, this.style});

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds =
        (DateTime.tryParse(widget.expires)
                    ?.difference(DateTime.now())
                    .inSeconds ??
                0)
            .clamp(0, 600);
    return Center(
      child: Text(
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
        style: widget.style ?? Theme.of(context).textTheme.headlineMedium,
      ),
    );
  }
}
