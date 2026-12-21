import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../ui.dart';
import 'legal_page.dart';

/// Couleur de marque WhatsApp, utilisée seulement pour l'icône.
const _whatsappGreen = Color(0xFF25D366);

/// Ce que le code WhatsApp permet de faire.
enum WhatsappCodePurpose {
  /// Connexion ou inscription : Supabase Auth crée la session.
  signIn,

  /// Vérification du numéro d'un compte déjà connecté (phone_change).
  verifyNumber,
}

/// Message clair pour les erreurs de connexion par code WhatsApp.
String whatsappOtpError(Object error) {
  if (error is FormatException) return error.message;
  if (error is AuthException) {
    final code = (error.code ?? '').toLowerCase();
    final msg = error.message.toLowerCase();
    // Messages écrits par la fonction d'envoi (déjà en français).
    if (error.message.contains('WhatsApp') || error.message.contains('+243')) {
      return error.message;
    }
    if (code == 'otp_expired' ||
        msg.contains('token has expired') ||
        msg.contains('invalid') && msg.contains('token')) {
      return 'Code incorrect ou expiré. Vérifiez le code reçu sur WhatsApp ou demandez-en un nouveau.';
    }
    if (code == 'otp_disabled' ||
        msg.contains('signups not allowed') ||
        msg.contains('user not found')) {
      return 'Aucun compte eREA n’est lié à ce numéro WhatsApp. Créez un compte, ou connectez-vous par email puis vérifiez votre numéro dans votre profil.';
    }
    if (code == 'phone_exists' ||
        msg.contains('phone number already') ||
        msg.contains('already registered')) {
      return 'Ce numéro WhatsApp est déjà lié à un autre compte eREA.';
    }
    if (code == 'over_sms_send_rate_limit' ||
        msg.contains('only request this after') ||
        msg.contains('rate limit')) {
      return 'Patientez une minute avant de demander un nouveau code.';
    }
    if (code == 'phone_provider_disabled' ||
        msg.contains('unsupported phone provider') ||
        msg.contains('phone signups are disabled')) {
      return 'La connexion par WhatsApp n’est pas encore activée. Utilisez votre email, Google ou Apple.';
    }
    if (code == 'sms_send_failed' || msg.contains('error sending')) {
      return 'Le code WhatsApp n’a pas pu être envoyé. Réessayez dans un instant.';
    }
    if (code == 'unexpected_failure' && msg.contains('database')) {
      return 'Ce numéro WhatsApp est déjà utilisé par un compte eREA. Connectez-vous par email, puis vérifiez votre numéro dans votre profil.';
    }
  }
  return friendlyError(error);
}

/// Saisie du numéro WhatsApp pour se connecter ou créer un compte.
class WhatsappAuthPage extends StatefulWidget {
  final bool register;
  const WhatsappAuthPage({super.key, this.register = false});

  @override
  State<WhatsappAuthPage> createState() => _WhatsappAuthPageState();
}

class _WhatsappAuthPageState extends State<WhatsappAuthPage> {
  final key = GlobalKey<FormState>();
  final name = TextEditingController(), telephone = TextEditingController();
  bool accepted = false, sending = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    telephone.dispose();
    super.dispose();
  }

  Map<String, dynamic>? get _signupData {
    if (!widget.register) return null;
    final product = app(context).product.name;
    return {
      'full_name': name.text.trim(),
      'requested_role': product,
      'app_role': product,
    };
  }

  Future<void> _send() async {
    if (sending) return;
    FocusScope.of(context).unfocus();
    if (!key.currentState!.validate()) return;
    if (widget.register && !accepted) {
      setState(
        () => error = 'Veuillez accepter les conditions générales et la politique de confidentialité pour créer votre compte.',
      );
      return;
    }
    final controller = app(context);
    final db = controller.repository.db;
    final data = _signupData;
    setState(() {
      sending = true;
      error = null;
    });
    try {
      final number = phone(telephone.text);
      await db.auth
          .signInWithOtp(
            phone: number,
            shouldCreateUser: widget.register,
            data: data,
          )
          .timeout(const Duration(seconds: 25));
      if (!mounted) return;
      setState(() => sending = false);
      final done = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: controller,
            child: WhatsappCodePage(
              phone: number,
              purpose: WhatsappCodePurpose.signIn,
              resend: () => db.auth.signInWithOtp(
                phone: number,
                shouldCreateUser: widget.register,
                data: data,
              ),
              controller: controller,
            ),
          ),
        ),
      );
      if (done == true && mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          sending = false;
          error = whatsappOtpError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? ReaColors.darkTextMuted : ReaColors.textMuted;
    return Screen(
      widget.register ? 'Inscription par WhatsApp' : 'Connexion par WhatsApp',
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(24),
        children: [
          const Center(
            child: FaIcon(
              FontAwesomeIcons.whatsapp,
              size: 44,
              color: _whatsappGreen,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            tr(
              'Nous envoyons un code à 6 chiffres sur votre WhatsApp. Saisissez-le à l’étape suivante.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, height: 1.45, color: muted),
          ),
          const SizedBox(height: 22),
          Form(
            key: key,
            child: Column(
              children: [
                if (widget.register)
                  Field(
                    'Nom complet',
                    name,
                    icon: Icons.person_outline_rounded,
                    validator: (v) => (v ?? '').trim().length >= 2
                        ? null
                        : tr('Indiquez votre nom.'),
                  ),
                Field(
                  'Téléphone WhatsApp (+243)',
                  telephone,
                  icon: Icons.phone_android_outlined,
                  keyboard: TextInputType.phone,
                  inputAction: TextInputAction.done,
                  hint: '0812345678',
                  helper: 'Exemple : 0812345678 ou +243 812 345 678',
                  validator: (v) {
                    try {
                      phone(v ?? '');
                      return null;
                    } catch (e) {
                      return friendlyError(e);
                    }
                  },
                ),
              ],
            ),
          ),
          if (widget.register)
            Material(
              color: Colors.transparent,
              child: CheckboxListTile(
                value: accepted,
                onChanged: (v) => setState(() => accepted = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: ReaColors.yellow,
                checkColor: ReaColors.black,
                title: Text(
                  tr(
                    'J’accepte les conditions et la politique de confidentialité.',
                  ),
                  style: TextStyle(fontSize: 12, height: 1.35, color: muted),
                ),
                subtitle: GestureDetector(
                  onTap: () => open(context, const LegalPage()),
                  child: Text(
                    tr('Consulter les conditions'),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? ReaColors.yellow : ReaColors.accentInk,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ),
          if (error != null) _ErrorText(error!),
          const SizedBox(height: 12),
          ReaButton(
            label: tr('Recevoir le code sur WhatsApp'),
            leading: const FaIcon(
              FontAwesomeIcons.whatsapp,
              size: 19,
              color: ReaColors.black,
            ),
            isLoading: sending,
            onPressed: sending ? null : _send,
          ),
        ],
      ),
    );
  }
}

/// Saisie du code reçu sur WhatsApp, avec renvoi après 60 secondes.
class WhatsappCodePage extends StatefulWidget {
  final String phone;
  final WhatsappCodePurpose purpose;
  final Future<void> Function() resend;

  /// Contrôleur de l'app (aussi fourni par BlocProvider à la page).
  final AppController controller;

  const WhatsappCodePage({
    super.key,
    required this.phone,
    required this.purpose,
    required this.resend,
    required this.controller,
  });

  @override
  State<WhatsappCodePage> createState() => _WhatsappCodePageState();
}

class _WhatsappCodePageState extends State<WhatsappCodePage> {
  static const _resendDelay = 60;
  final code = TextEditingController();
  Timer? _timer;
  int _wait = _resendDelay;
  bool verifying = false, resending = false;
  String? error, info;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    code.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _wait = _resendDelay);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _wait = _wait > 0 ? _wait - 1 : 0);
      if (_wait == 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    final token = code.text.trim();
    if (verifying) return;
    if (!RegExp(r'^[0-9]{6}$').hasMatch(token)) {
      setState(() => error = 'Saisissez les 6 chiffres reçus sur WhatsApp.');
      return;
    }
    setState(() {
      verifying = true;
      error = null;
      info = null;
    });
    final controller = widget.controller;
    try {
      await controller.repository.db.auth
          .verifyOTP(
            phone: widget.phone,
            token: token,
            type: widget.purpose == WhatsappCodePurpose.signIn
                ? OtpType.sms
                : OtpType.phoneChange,
          )
          .timeout(const Duration(seconds: 20));
      // Le profil (numéro vérifié) est mis à jour côté serveur juste après.
      for (var attempt = 0; attempt < 8; attempt++) {
        await controller.refresh(forceWait: true);
        final profile = controller.state.profile;
        if (profile != null &&
            (widget.purpose == WhatsappCodePurpose.signIn ||
                profile['phone_verified_at'] != null)) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          verifying = false;
          error = whatsappOtpError(e);
        });
      }
    }
  }

  Future<void> _resend() async {
    if (resending || _wait > 0) return;
    setState(() {
      resending = true;
      error = null;
      info = null;
    });
    try {
      await widget.resend().timeout(const Duration(seconds: 25));
      if (!mounted) return;
      code.clear();
      setState(() {
        resending = false;
        info = 'Nouveau code envoyé sur WhatsApp.';
      });
      _startTimer();
    } catch (e) {
      if (mounted) {
        setState(() {
          resending = false;
          error = whatsappOtpError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? ReaColors.darkTextMuted : ReaColors.textMuted;
    return Screen(
      'Code WhatsApp',
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(24),
        children: [
          const Center(
            child: FaIcon(
              FontAwesomeIcons.whatsapp,
              size: 44,
              color: _whatsappGreen,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${tr('Saisissez le code envoyé sur WhatsApp au')} ${widget.phone}.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, height: 1.45, color: muted),
          ),
          const SizedBox(height: 22),
          TextField(
            key: const Key('whatsapp-otp-code'),
            controller: code,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: 10,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: '••••••',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onChanged: (value) {
              if (value.length == 6) _verify();
            },
            onSubmitted: (_) => _verify(),
          ),
          if (error != null) _ErrorText(error!),
          if (info != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                tr(info!),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF15803D),
                ),
              ),
            ),
          const SizedBox(height: 18),
          ReaButton(
            label: tr('Valider le code'),
            isLoading: verifying,
            onPressed: verifying ? null : _verify,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _wait > 0 || resending ? null : _resend,
              child: Text(
                _wait > 0
                    ? '${tr('Renvoyer le code dans')} $_wait s'
                    : tr(resending ? 'Envoi…' : 'Renvoyer le code'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  final String message;
  const _ErrorText(this.message);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        message,
        key: const Key('whatsapp-otp-error'),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12.5,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
        ),
      ),
    );
  }
}

/// Envoie un code au numéro du profil puis ouvre la saisie (phone_change).
/// Renvoie true quand le numéro est vérifié.
Future<bool> verifyProfileNumber(BuildContext context, String number) async {
  final controller = app(context);
  final auth = controller.repository.db.auth;
  final user = auth.currentUser;
  final digits = number.replaceAll('+', '');
  // Déjà prouvé dans Supabase Auth : on rafraîchit seulement le profil.
  if (user?.phone == digits && user?.phoneConfirmedAt != null) {
    final profile = controller.state.profile ?? const {};
    await controller.repository.rpc('save_profile', {
      'p_name': profile['full_name'] ?? '',
      'p_phone': number,
      'p_avatar': profile['avatar_path'],
      'p_role': controller.product.name,
    });
    await controller.refresh(forceWait: true);
    return true;
  }
  await auth
      .updateUser(UserAttributes(phone: number))
      .timeout(const Duration(seconds: 25));
  if (!context.mounted) return false;
  final done = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => BlocProvider.value(
        value: controller,
        child: WhatsappCodePage(
          phone: number,
          purpose: WhatsappCodePurpose.verifyNumber,
          resend: () => auth.resend(type: OtpType.phoneChange, phone: number),
          controller: controller,
        ),
      ),
    ),
  );
  return done == true;
}
