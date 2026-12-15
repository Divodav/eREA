import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/external_navigation.dart';
import '../../domain.dart';
import '../../ui.dart';

/// Écran « Autorisations », montré une fois par téléphone juste après la
/// connexion ou l'inscription, avant l'accueil.
///
/// Il explique en une page pourquoi eREA a besoin de la position et des
/// notifications, puis enchaîne les demandes système sur « Continuer ».
/// Rien n'est bloquant : « Plus tard » ouvre l'app, et chaque autorisation
/// reste redemandée au moment utile (estimation, passage en ligne,
/// Paramètres). L'appareil photo et la galerie ne sont pas demandés ici :
/// le système les propose au moment de choisir une photo, et la galerie
/// récente (sélecteur Android 13+ / iOS) ne demande aucune autorisation.
const permissionsIntroSeenKey = 'erea_permissions_intro_seen';

class PermissionsGate extends StatefulWidget {
  final Widget child;
  const PermissionsGate({super.key, required this.child});

  @override
  State<PermissionsGate> createState() => _PermissionsGateState();
}

class _PermissionsGateState extends State<PermissionsGate> {
  bool? _seen;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        setState(() => _seen = prefs.getBool(permissionsIntroSeenKey) == true);
      }
    });
  }

  Future<void> _done() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(permissionsIntroSeenKey, true);
    if (mounted) setState(() => _seen = true);
  }

  @override
  Widget build(BuildContext context) {
    final seen = _seen;
    if (seen == null) return const Scaffold(body: SizedBox.shrink());
    if (seen) return widget.child;
    return PermissionsPage(onDone: _done);
  }
}

enum _Status { unknown, granted, denied }

class PermissionsPage extends StatefulWidget {
  final Future<void> Function() onDone;
  const PermissionsPage({super.key, required this.onDone});

  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage> {
  var _location = _Status.unknown;
  var _notifications = _Status.unknown;
  var _asking = false;

  @override
  void initState() {
    super.initState();
    _readStatus();
  }

  Future<void> _readStatus() async {
    _Status location;
    try {
      final permission = await Geolocator.checkPermission();
      location =
          permission == LocationPermission.always ||
              permission == LocationPermission.whileInUse
          ? _Status.granted
          : _Status.unknown;
    } catch (_) {
      location = _Status.unknown;
    }
    final notifications = await EreaPushNotifications.hasPermission()
        ? _Status.granted
        : _Status.unknown;
    if (!mounted) return;
    setState(() {
      _location = location;
      _notifications = notifications;
    });
  }

  Future<void> _continue() async {
    if (_asking) return;
    setState(() => _asking = true);
    final controller = app(context);
    // Position d'abord : c'est elle qui sert dès l'accueil (pros à proximité,
    // passage en ligne). Puis les notifications.
    if (_location != _Status.granted) {
      try {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        _location =
            permission == LocationPermission.always ||
                permission == LocationPermission.whileInUse
            ? _Status.granted
            : _Status.denied;
      } catch (_) {
        _location = _Status.denied;
      }
      if (mounted) setState(() {});
    }
    if (_notifications != _Status.granted) {
      try {
        _notifications = await controller.enablePushNotifications()
            ? _Status.granted
            : _Status.denied;
      } catch (_) {
        _notifications = _Status.denied;
      }
      if (mounted) setState(() {});
    }
    await widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pro = app(context).product == Product.pro;
    final items = [
      _PermissionItem(
        icon: Icons.location_on_rounded,
        title: 'Position',
        message: pro
            ? 'Pour recevoir les demandes autour de vous et guider le client jusqu’à vous.'
            : 'Pour trouver les professionnels proches et suivre leur arrivée.',
        status: _location,
      ),
      _PermissionItem(
        icon: Icons.notifications_active_rounded,
        title: 'Notifications',
        message: pro
            ? 'Pour être prévenu d’une nouvelle demande, même téléphone verrouillé.'
            : 'Pour savoir quand un professionnel accepte et arrive.',
        status: _notifications,
      ),
      _PermissionItem(
        icon: Icons.photo_camera_rounded,
        title: 'Appareil photo et galerie',
        message: pro
            ? 'Demandés seulement au moment d’ajouter votre photo ou vos pièces d’identité.'
            : 'Demandés seulement au moment d’ajouter votre photo de profil.',
        status: null,
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 56,
                maxWidth: 520,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Autorisez eREA'),
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      color: isDark ? ReaColors.white : ReaColors.black,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'Deux autorisations suffisent pour que tout fonctionne. Vous pourrez les modifier à tout moment dans les réglages du téléphone.',
                    ),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      height: 1.45,
                      color: isDark
                          ? ReaColors.darkTextMuted
                          : ReaColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 28),
                  for (final item in items) ...[
                    _PermissionRow(item: item),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 20),
                  ReaButton(
                    label: tr('Continuer'),
                    isLoading: _asking,
                    onPressed: _asking ? null : _continue,
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton(
                      onPressed: _asking ? null : widget.onDone,
                      child: Text(tr('Plus tard')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionItem {
  final IconData icon;
  final String title, message;
  final _Status? status;
  const _PermissionItem({
    required this.icon,
    required this.title,
    required this.message,
    required this.status,
  });
}

class _PermissionRow extends StatelessWidget {
  final _PermissionItem item;
  const _PermissionRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = item.status;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : ReaColors.greyCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark ? ReaColors.darkRaised : ReaColors.goldLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              item.icon,
              size: 21,
              color: isDark ? ReaColors.yellow : ReaColors.accentInk,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(item.title),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tr(item.message),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.4,
                    color: isDark
                        ? ReaColors.darkTextMuted
                        : ReaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (status == _Status.granted)
            const Padding(
              padding: EdgeInsets.only(left: 8, top: 2),
              child: Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: ReaColors.success,
              ),
            )
          else if (status == _Status.denied)
            const Padding(
              padding: EdgeInsets.only(left: 8, top: 2),
              child: Icon(
                Icons.remove_circle_outline_rounded,
                size: 20,
                color: ReaColors.textSubtle,
              ),
            ),
        ],
      ),
    );
  }
}
