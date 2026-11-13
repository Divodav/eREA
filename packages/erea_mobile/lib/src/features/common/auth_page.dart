import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../ui.dart';
import 'legal_page.dart';
import 'password_page.dart';
import 'social_auth.dart';

class AuthPage extends StatefulWidget {
  final bool register;
  const AuthPage({super.key, this.register = false});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final key = GlobalKey<FormState>();
  final name = TextEditingController(),
      telephone = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController();
  late bool isRegister;
  bool accepted = false;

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

  Future<void> submit() async {
    FocusScope.of(context).unfocus();
    if (!key.currentState!.validate()) return;
    final controller = app(context);
    final wasRegister = isRegister;
    final welcomeName = name.text.trim();
    final done = await controller.perform(() async {
      if (isRegister) {
        if (!accepted) {
          throw StateError(
            'Veuillez accepter les conditions générales et la politique de confidentialité pour créer votre compte.',
          );
        }
        final normalizedPhone = phone(telephone.text);
        final phoneAvailable = await controller.repository.rpc(
          'check_phone_available',
          {'p_phone': normalizedPhone},
        );
        if (phoneAvailable == false) {
          throw StateError(
            'Ce numéro de téléphone ($normalizedPhone) est déjà associé à un compte eREA. Connectez-vous ou utilisez un autre numéro.',
          );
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
        await controller.refresh(forceWait: true);
      }
      return true;
    });
    if (done == true && mounted) {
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

  @override
  Widget build(BuildContext context) {
    final pro = app(context).product == Product.pro;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? ReaColors.black : ReaColors.grey,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Center(
                    child: ReaLogo(
                      height: 72,
                      isDark: isDark,
                      heroTag: 'app_logo',
                      animated: true,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    tr(
                      pro
                          ? 'Espace Professionnel'
                          : 'Votre service beauté en direct',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? ReaColors.white : ReaColors.black,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      pro
                          ? 'Gérez vos prestations, votre statut Live et vos revenus.'
                          : 'Coiffure homme, Nails & Make-up à Kinshasa.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: isDark
                          ? const Color(0xFF9CA3AF)
                          : ReaColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 28),

                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? ReaColors.darkCard
                          : const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => switchMode(false),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !isRegister
                                    ? (isDark
                                          ? const Color(0xFF2E2E33)
                                          : ReaColors.white)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: !isRegister
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.08,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Text(
                                tr('Connexion'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  fontWeight: !isRegister
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: !isRegister
                                      ? (isDark
                                            ? ReaColors.white
                                            : ReaColors.black)
                                      : ReaColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => switchMode(true),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isRegister
                                    ? (isDark
                                          ? const Color(0xFF2E2E33)
                                          : ReaColors.white)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: isRegister
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.08,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Text(
                                tr('Créer un compte'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  fontWeight: isRegister
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isRegister
                                      ? (isDark
                                            ? ReaColors.white
                                            : ReaColors.black)
                                      : ReaColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  BlocBuilder<AppController, AppState>(
                    builder: (context, state) {
                      final err = state.error;
                      if (err == null || err.trim().isEmpty) {
                        return const SizedBox(height: 6);
                      }
                      final lower = err.toLowerCase();
                      final isAccountExists =
                          lower.contains('existe déjà') ||
                          lower.contains('associé à un');
                      final isBadCredentials =
                          lower.contains('incorrect') ||
                          lower.contains('identifiants');
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: ReaColors.error.withValues(
                              alpha: isDark ? 0.16 : 0.09,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: ReaColors.error.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: ReaColors.error,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      err,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 13,
                                        height: 1.4,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? const Color(0xFFFCA5A5)
                                            : const Color(0xFF991B1B),
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: app(context).dismissError,
                                    child: Icon(
                                      Icons.close,
                                      size: 18,
                                      color: isDark
                                          ? const Color(0xFFFCA5A5)
                                          : const Color(0xFF991B1B),
                                    ),
                                  ),
                                ],
                              ),
                              if (isRegister && isAccountExists) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    FilledButton.tonalIcon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: ReaColors.yellow,
                                        foregroundColor: ReaColors.black,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () => switchMode(false),
                                      icon: const Icon(Icons.login, size: 16),
                                      label: Text(
                                        tr('Se connecter avec ce compte'),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () => open(
                                        context,
                                        PasswordPage(
                                          initialEmail: email.text.trim(),
                                        ),
                                      ),
                                      child: Text(
                                        tr('Mot de passe oublié ?'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? ReaColors.white
                                              : ReaColors.black,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ] else if (!isRegister && isBadCredentials) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () => open(
                                        context,
                                        PasswordPage(
                                          initialEmail: email.text.trim(),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.lock_reset,
                                        size: 16,
                                      ),
                                      label: Text(
                                        tr('Réinitialiser le mot de passe'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? ReaColors.yellow
                                              : ReaColors.black,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () => switchMode(true),
                                      child: Text(
                                        tr('Créer un compte →'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? const Color(0xFFD4D4D8)
                                              : ReaColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  if (SocialAuth.googleAvailable ||
                      SocialAuth.appleAvailable) ...[
                    Row(
                      children: [
                        if (SocialAuth.googleAvailable)
                          Expanded(
                            child: ActionButton(
                              'Google',
                              secondary: true,
                              leading: const GoogleLogo(size: 20),
                              onPressed: () => app(context).perform(
                                () => SocialAuth.signInWithGoogle(
                                  app(context).repository.db,
                                  app(context).product,
                                ),
                              ),
                            ),
                          ),
                        if (SocialAuth.googleAvailable &&
                            SocialAuth.appleAvailable)
                          const SizedBox(width: 10),
                        if (SocialAuth.appleAvailable)
                          Expanded(
                            child: ActionButton(
                              'Apple',
                              secondary: true,
                              leading: FaIcon(
                                FontAwesomeIcons.apple,
                                size: 20,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.black,
                              ),
                              onPressed: () => app(context).perform(
                                () => SocialAuth.signInWithApple(
                                  app(context).repository.db,
                                  app(context).product,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: isDark
                                ? ReaColors.darkBorder
                                : ReaColors.greyBorder,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            tr('ou'),
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? const Color(0xFF71717A)
                                  : ReaColors.textSubtle,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Divider(
                            color: isDark
                                ? ReaColors.darkBorder
                                : ReaColors.greyBorder,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],

                  Form(
                    key: key,
                    child: Column(
                      children: [
                        if (isRegister) ...[
                          Field(
                            'Nom complet',
                            name,
                            icon: Icons.person_outline,
                          ),
                          Field(
                            'Téléphone WhatsApp (+243)',
                            telephone,
                            icon: Icons.phone_android_outlined,
                            keyboard: TextInputType.phone,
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
                        Field(
                          'Email',
                          email,
                          icon: Icons.mail_outline,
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
                          icon: Icons.lock_outline,
                          secret: true,
                          validator: (v) => (v?.length ?? 0) >= 8
                              ? null
                              : tr('8 caractères minimum.'),
                        ),
                        if (isRegister)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: CheckboxListTile(
                              value: accepted,
                              onChanged: (v) =>
                                  setState(() => accepted = v ?? false),
                              controlAffinity: ListTileControlAffinity.leading,
                              contentPadding: EdgeInsets.zero,
                              activeColor: ReaColors.yellow,
                              checkColor: ReaColors.black,
                              title: Text(
                                tr(
                                  'J’accepte les conditions et la politique de confidentialité.',
                                ),
                                style: const TextStyle(fontSize: 12),
                              ),
                              subtitle: GestureDetector(
                                onTap: () => open(context, const LegalPage()),
                                child: Text(
                                  tr('Consulter les conditions'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark
                                        ? ReaColors.yellow
                                        : ReaColors.black,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        ActionButton(
                          isRegister ? 'Créer mon compte' : 'Se connecter',
                          onPressed: submit,
                        ),
                      ],
                    ),
                  ),

                  if (!isRegister) ...[
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: () => open(
                          context,
                          PasswordPage(initialEmail: email.text.trim()),
                        ),
                        child: Text(
                          tr('Mot de passe oublié ?'),
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFFD4D4D8)
                                : ReaColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
