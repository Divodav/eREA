import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../ui.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<AppController, AppState>(
      builder: (context, state) => Screen(
        'Notifications',
        action: state.notifications.isEmpty
            ? null
            : TextButton.icon(
                onPressed: () => app(context).perform(
                  () => app(context).repository.rpc('mark_notifications_read'),
                ),
                icon: const Icon(Icons.done_all, size: 16),
                label: Text(tr('Tout lire')),
                style: TextButton.styleFrom(
                  foregroundColor: ReaColors.yellow,
                ),
              ),
        child: state.notifications.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: ReaColors.yellow.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          size: 38,
                          color: ReaColors.yellow,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        tr('Aucune notification pour le moment'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr(
                          'Les alertes sur vos commandes, arrivées d’artisan et promotions apparaîtront ici.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : ReaColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                itemCount: state.notifications.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final n = state.notifications[i];
                  final read = n['is_read'] == true;
                  final title = n['title']?.toString() ?? tr('Notification');
                  final body = n['body']?.toString() ?? '';

                  IconData icon = Icons.notifications_outlined;
                  if (title.toLowerCase().contains('commande') ||
                      body.toLowerCase().contains('commande')) {
                    icon = Icons.content_cut;
                  } else if (title.toLowerCase().contains('paiement') ||
                      body.toLowerCase().contains('espèces') ||
                      body.toLowerCase().contains('wallet')) {
                    icon = Icons.payments_outlined;
                  } else if (title.toLowerCase().contains('valid') ||
                      title.toLowerCase().contains('confirm')) {
                    icon = Icons.verified_outlined;
                  }

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E22) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: !read
                            ? ReaColors.yellow.withValues(alpha: 0.5)
                            : (isDark
                                ? ReaColors.darkBorder
                                : ReaColors.greyBorder),
                        width: !read ? 1.5 : 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.2 : 0.03,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: ReaColors.yellow.withValues(
                              alpha: !read ? 0.2 : 0.1,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            icon,
                            color: ReaColors.yellow,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontWeight: !read
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  if (!read)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: ReaColors.yellow,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                body,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: isDark
                                      ? const Color(0xFFD4D4D8)
                                      : const Color(0xFF4B5563),
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                displayDate(n['created_at']),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? const Color(0xFF71717A)
                                      : ReaColors.textSubtle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
