import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/rea_colors.dart';
import '../../core/theme/rea_text_styles.dart';
import '../../core/router/app_router.dart';

class ShellPage extends StatelessWidget {
  final Widget child;
  const ShellPage({super.key, required this.child});

  static const _tabs = [
    _Tab(route: AppRoutes.home,      icon: Icons.home_rounded,       label: 'Accueil'),
    _Tab(route: AppRoutes.search,    icon: Icons.search_rounded,      label: 'Recherche'),
    _Tab(route: AppRoutes.bookings,  icon: Icons.calendar_month_rounded, label: 'Réservations'),
    _Tab(route: AppRoutes.messages,  icon: Icons.chat_bubble_rounded, label: 'Messages'),
    _Tab(route: AppRoutes.profile,   icon: Icons.person_rounded,      label: 'Profil'),
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final idx = _tabs.indexWhere((t) => location.startsWith(t.route));
    return idx >= 0 ? idx : 0;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _currentIndex(context);
    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: ReaColors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_tabs.length, (i) {
                final tab = _tabs[i];
                final isActive = i == currentIndex;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => context.go(tab.route),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: isActive
                            ? ReaColors.yellow.withOpacity(0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            tab.icon,
                            color: isActive
                                ? ReaColors.black
                                : const Color(0xFF9CA3AF),
                            size: 24,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tab.label,
                            style: ReaTextStyles.caption.copyWith(
                              color: isActive
                                  ? ReaColors.black
                                  : const Color(0xFF9CA3AF),
                              fontWeight: isActive
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab {
  final String route;
  final IconData icon;
  final String label;
  const _Tab({required this.route, required this.icon, required this.label});
}
