import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

import '../helpers.dart';
import 'error_strip.dart';

class Screen extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? bottom, action;
  final bool showBackButton;

  const Screen(
    this.title, {
    super.key,
    required this.child,
    this.bottom,
    this.action,
    this.showBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(title),
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: isDark ? ReaColors.white : ReaColors.black,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: showBackButton && Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                tooltip: tr('Retour'),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        actions: [
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: action!,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const ErrorStrip(),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: isDark ? ReaColors.darkCard : ReaColors.white,
                  border: Border(
                    top: BorderSide(
                      color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
                      width: 1,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: bottom,
              ),
            ),
    );
  }
}
