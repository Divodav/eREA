import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../ui.dart';
import 'legal_page.dart';
import 'password_page.dart';
import 'social_auth.dart';
import 'whatsapp_auth_page.dart';

class AuthPage extends StatefulWidget {
  final bool register;
  const AuthPage({super.key, this.register = false});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  static const _warmSurface = ReaColors.warmSurface;
  static const _hairline = ReaColors.hairline;
  static const _accentInk = ReaColors.accentInk;

  final key = GlobalKey<FormState>();
  final name = TextEditingController(),
      telephone = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController();
  late bool isRegister;
  bool accepted = false;
  String? _authAction;

  bool get _authBusy => _authAction != null;

  @override
  void initState() {
    super.initState();
    isRegister = widget.register;
  }

  @override
  void dispose() {
    name.dispose();
    telephone.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void switchMode(bool registerMode) {
    if (isRegister == registerMode) return;
    app(context).dismissError();
    setState(() => isRegister = registerMode);
  }

  /// Numéro WhatsApp obligatoire pour tous : après l'acceptation d'une
  /// commande, client et pro s'appellent sur WhatsApp.
  bool get _phoneRequired => true;

  Future<void> submit() async {
    if (_authBusy) return;
    FocusScope.of(context).unfocus();
    if (!key.currentState!.validate()) return;
    final controller = app(context);
    final wasRegister = isRegister;
    final welcomeName = name.text.trim();
    var signedIn = false;
    setState(() => _authAction = 'password');
    final done = await controller.perform(() async {
      if (isRegister) {
        if (!accepted) {
          throw StateError(
            'Veuillez accepter les conditions générales et la politique de confidentialité pour créer votre compte.',
          );
        }
        final String? normalizedPhone =
            !_phoneRequired && telephone.text.trim().isEmpty
            ? null
            : phone(telephone.text);
        if (normalizedPhone != null) {
          final phoneAvailable = await controller.repository.rpc(
            'check_phone_available',
            {'p_phone': normalizedPhone},
          );
          if (phoneAvailable == false) {
            throw StateError(
              'Ce numéro de téléphone ($normalizedPhone) est déjà associé à un compte eREA. Connectez-vous ou utilisez un autre numéro.',
            );
          }
        }
        final result = await controller.repository.db.auth.signUp(
          email: email.text.trim().toLowerCase(),
          password: password.text,
          emailRedirectTo: 'erea-${controller.product.name}://auth-callback',
          data: {
            'full_name': welcomeName,
            'phone_number': normalizedPhone,
            'requested_role': controller.product.name,
            'app_role': controller.product.name,
          },
        );
        if (result.user != null &&
            (result.user!.identities?.isEmpty ?? false)) {
          throw StateError(
            'Un compte existe déjà avec cette adresse email. Connectez-vous ou utilisez « Mot de passe oublié ? ».',
          );
        }
        if (result.session != null) {
          signedIn = true;
          await controller.refresh(forceWait: true);
        } else if (mounted) {
          await showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(tr('Vérifiez votre boîte mail')),
              content: Text(
                tr(
                  'Confirmez votre adresse avec le lien reçu avant de vous connecter.',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(tr('Compris')),
                ),
              ],
            ),
          );
        }
      } else {
        await controller.repository.db.auth.signInWithPassword(
          email: email.text.trim().toLowerCase(),
          password: password.text,
        );
        signedIn = true;
        await controller.refresh(forceWait: true);
      }
      return true;
    });
    if (done == true && signedIn) {
      await _awaitAccount(controller);
    }
    if (!mounted) return;
    setState(() => _authAction = null);
    if (done == true && signedIn && mounted) {
      if (wasRegister) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF15803D),
            content: Text(
              welcomeName.isNotEmpty
                  ? 'Bienvenue sur eREA, $welcomeName ! Votre compte est prêt.'
                  : 'Bienvenue sur eREA ! Votre compte est prêt.',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }
      if (Navigator.of(context).canPop()) {
        back(context);
      }
    }
  }

  Future<void> _awaitAccount(AppController controller) async {
    for (var attempt = 0; attempt < 8; attempt++) {
      if (!mounted) return;
      if (controller.state.profile != null) return;
      await controller.refresh(forceWait: true);
      if (!mounted) return;
      if (controller.state.profile != null) return;
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
  }

  Future<void> _social(Future<void> Function() action, String kind) async {
    if (_authBusy) return;
    setState(() => _authAction = kind);
    final controller = app(context);
    final done = await controller.perform(() async {
      await action();
      return true;
    });
    if (done == true && controller.repository.db.auth.currentUser != null) {
      await _awaitAccount(controller);
    }
    if (!mounted) return;
    setState(() => _authAction = null);
    if (done == true &&
        controller.state.profile != null &&
        Navigator.of(context).canPop()) {
      back(context);
    }
  }

  /// Connexion ou inscription par code WhatsApp (Supabase Auth + Kapso).
  Future<void> _whatsapp() async {
    if (_authBusy) return;
    final controller = app(context);
    controller.dismissError();
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: controller,
          child: WhatsappAuthPage(register: isRegister),
        ),
      ),
    );
    if (done != true || !mounted) return;
    setState(() => _authAction = 'whatsapp');
    await _awaitAccount(controller);
    if (!mounted) return;
    setState(() => _authAction = null);
    if (controller.state.profile != null && Navigator.of(context).canPop()) {
      back(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pro = app(context).product == Product.pro;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? ReaColors.black : _warmSurface;

    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ReaLogo(height: 42, isDark: isDark, heroTag: 'app_logo'),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? ReaColors.yellow.withValues(alpha: 0.16)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isDark
                                ? ReaColors.yellow.withValues(alpha: 0.35)
                                : _hairline,
                          ),
                        ),
                        child: Text(
                          pro ? 'PRO' : 'CLIENT',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: isDark ? ReaColors.yellow : ReaColors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    tr(isRegister ? 'Créer votre compte' : 'Bon retour'),
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 26,
                      height: 1.08,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                      color: isDark ? ReaColors.white : ReaColors.black,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    tr(
                      isRegister
                          ? pro
                                ? 'Présentez votre activité et commencez à recevoir des demandes.'
                                : 'Quelques informations et votre espace beauté est prêt.'
                          : pro
                          ? 'Connectez-vous pour gérer vos prestations et votre profil professionnel.'
                          : 'Connectez-vous pour retrouver vos commandes et vos adresses.',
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
                  const SizedBox(height: 20),
                  _modeSwitch(isDark),
                  const SizedBox(height: 16),
                  BlocBuilder<AppController, AppState>(
                    builder: (context, state) {
                      final error = state.error;
                      if (error == null || error.trim().isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _AuthErrorBanner(
                          error: error,
                          isRegister: isRegister,
                          isDark: isDark,
                          onClose: app(context).dismissError,
                          onLogin: () => switchMode(false),
                          onRegister: () => switchMode(true),
                          onReset: () => open(
                            context,
                            PasswordPage(initialEmail: email.text.trim()),
                          ),
                        ),
                      );
                    },
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                    decoration: BoxDecoration(
                      color: isDark ? ReaColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isDark ? ReaColors.darkBorder : _hairline,
                      ),
                    ),
                    child: Form(
                      key: key,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isRegister) ...[
                            Field(
                              'Nom complet',
                              name,
                              icon: Icons.person_outline_rounded,
                            ),
                            Field(
                              _phoneRequired
                                  ? 'Téléphone WhatsApp (+243)'
                                  : 'Téléphone WhatsApp (+243) – facultatif',
                              telephone,
                              icon: Icons.phone_android_outlined,
                              keyboard: TextInputType.phone,
                              hint: '0812345678',
                              helper:
                                  'Exemple : 0812345678 ou +243 812 345 678',
                              validator: (v) {
                                if (!_phoneRequired &&
                                    (v ?? '').trim().isEmpty) {
                                  return null;
                                }
                                try {
                                  phone(v ?? '');
                                  return null;
                                } catch (e) {
                                  return friendlyError(e);
                                }
                              },
                            ),
                          ],
                          Field(
                            'Email',
                            email,
                            icon: Icons.mail_outline_rounded,
                            keyboard: TextInputType.emailAddress,
                            validator: (v) =>
                                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch(v ?? '')
                                ? null
                                : tr('Indiquez un email valide.'),
                          ),
                          Field(
                            'Mot de passe',
                            password,
                            icon: Icons.lock_outline_rounded,
                            secret: true,
                            validator: (v) => (v?.length ?? 0) >= 8
                                ? null
                                : tr('8 caractères minimum.'),
                          ),
                          if (isRegister)
                            Material(
                              color: Colors.transparent,
                              child: CheckboxListTile(
                                value: accepted,
                                onChanged: (v) =>
                                    setState(() => accepted = v ?? false),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                activeColor: ReaColors.yellow,
                                checkColor: ReaColors.black,
                                title: Text(
                                  tr(
                                    'J’accepte les conditions et la politique de confidentialité.',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    height: 1.35,
                                    color: isDark
                                        ? ReaColors.darkTextSoft
                                        : ReaColors.textMuted,
                                  ),
                                ),
                                subtitle: GestureDetector(
                                  onTap: () => open(context, const LegalPage()),
                                  child: Text(
                                    tr('Consulter les conditions'),
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12,
                                      color: isDark
                                          ? ReaColors.yellow
                                          : _accentInk,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 4),
                          ReaButton(
                            label: tr(
                              isRegister ? 'Créer mon compte' : 'Se connecter',
                            ),
                            isLoading: _authAction == 'password',
                            onPressed: _authBusy ? null : submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isRegister)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => open(
                          context,
                          PasswordPage(initialEmail: email.text.trim()),
                        ),
                        child: Text(
                          tr('Mot de passe oublié ?'),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: isDark
                                ? ReaColors.darkTextSoft
                                : ReaColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      tr('Ou continuer avec'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: isDark
                            ? ReaColors.textSubtle
                            : ReaColors.textSubtle,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (SocialAuth.appleAvailable)
                    Row(
                      children: [
                        Expanded(
                          child: ReaButton(
                            label: tr('Google'),
                            isSecondary: true,
                            leading: const GoogleLogo(size: 19),
                            isLoading: _authAction == 'google',
                            onPressed: _authBusy
                                ? null
                                : () => _social(
                                    () => SocialAuth.signInWithGoogle(
                                      app(context).repository.db,
                                      app(context).product,
                                    ),
                                    'google',
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ReaButton(
                            label: tr('Apple'),
                            isSecondary: true,
                            leading: FaIcon(
                              FontAwesomeIcons.apple,
                              size: 19,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            isLoading: _authAction == 'apple',
                            onPressed: _authBusy
                                ? null
                                : () => _social(
                                    () => SocialAuth.signInWithApple(
                                      app(context).repository.db,
                                      app(context).product,
                                    ),
                                    'apple',
                                  ),
                          ),
                        ),
                      ],
                    )
                  else
                    ReaButton(
                      label: tr('Continuer avec Google'),
                      isSecondary: true,
                      leading: const GoogleLogo(size: 19),
                      isLoading: _authAction == 'google',
                      onPressed: _authBusy
                          ? null
                          : () => _social(
                              () => SocialAuth.signInWithGoogle(
                                app(context).repository.db,
                                app(context).product,
                              ),
                              'google',
                            ),
                    ),
                  const SizedBox(height: 10),
                  ReaButton(
                    key: const Key('auth-whatsapp'),
                    label: tr(
                      isRegister
                          ? 'S’inscrire avec WhatsApp'
                          : 'Continuer avec WhatsApp',
                    ),
                    isSecondary: true,
                    leading: const FaIcon(
                      FontAwesomeIcons.whatsapp,
                      size: 19,
                      color: Color(0xFF25D366),
                    ),
                    isLoading: _authAction == 'whatsapp',
                    onPressed: _authBusy ? null : _whatsapp,
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: TextButton(
                      onPressed: () => open(context, const LegalPage()),
                      child: Text(
                        tr('Conditions générales & confidentialité'),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: isDark
                              ? ReaColors.textSubtle
                              : ReaColors.textSubtle,
                          decoration: TextDecoration.underline,
                        ),
                      ),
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

  Widget _modeSwitch(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? ReaColors.darkBorder : _hairline),
      ),
      child: Row(
        children: [
          _modeButton(
            'Connexion',
            !isRegister,
            isDark,
            () => switchMode(false),
          ),
          _modeButton(
            'Inscription',
            isRegister,
            isDark,
            () => switchMode(true),
          ),
        ],
      ),
    );
  }

  Widget _modeButton(
    String label,
    bool active,
    bool isDark,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: active
                ? (isDark ? const Color(0xFF2E2E33) : _warmSurface)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: active
                ? Border.all(
                    color: isDark
                        ? ReaColors.darkBorder
                        : const Color(0xFFE3DED2),
                  )
                : null,
          ),
          child: Text(
            tr(label),
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active
                  ? (isDark ? ReaColors.white : ReaColors.black)
                  : (isDark ? ReaColors.darkTextMuted : ReaColors.textMuted),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthErrorBanner extends StatelessWidget {
  final String error;
  final bool isRegister;
  final bool isDark;
  final VoidCallback onClose;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onReset;

  const _AuthErrorBanner({
    required this.error,
    required this.isRegister,
    required this.isDark,
    required this.onClose,
    required this.onLogin,
    required this.onRegister,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final lower = error.toLowerCase();
    final accountExists =
        lower.contains('existe déjà') || lower.contains('associé à un');
    final badCredentials =
        lower.contains('incorrect') || lower.contains('identifiants');
    final offline =
        lower.contains('connexion') ||
        lower.contains('réseau') ||
        lower.contains('temps');
    final tone = offline ? ReaColors.warning : ReaColors.error;
    final textColor = isDark
        ? (offline ? const Color(0xFFFCD34D) : const Color(0xFFFCA5A5))
        : (offline ? const Color(0xFF92400E) : const Color(0xFF991B1B));

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                offline ? Icons.cloud_off_rounded : Icons.error_outline_rounded,
                size: 19,
                color: tone,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  error,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
              InkWell(
                onTap: onClose,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close, size: 17, color: textColor),
                ),
              ),
            ],
          ),
          if (isRegister && accountExists) ...[
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton(
                  onPressed: onLogin,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(tr('Se connecter avec ce compte')),
                ),
                TextButton(
                  onPressed: onReset,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(tr('Mot de passe oublié ?')),
                ),
              ],
            ),
          ] else if (!isRegister && badCredentials) ...[
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton(
                  onPressed: onReset,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(tr('Réinitialiser le mot de passe')),
                ),
                TextButton(
                  onPressed: onRegister,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(tr('Créer un compte')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
