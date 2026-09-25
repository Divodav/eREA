import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:erea_ui/erea_ui.dart';
import '../../../core/widgets/rea_button.dart';
import '../../../core/widgets/rea_text_field.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailCtrl = TextEditingController();
  bool _isLoading = false;
  bool _sent = false;

  Future<void> _send() async {
    setState(() => _isLoading = true);
    // TODO: Supabase resetPasswordForEmail
    await Future.delayed(const Duration(seconds: 1));
    setState(() {
      _isLoading = false;
      _sent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.white,
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('Mot de passe oublié'),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: _sent
            ? _SuccessView()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  Text(
                    'Entrez votre adresse e-mail pour recevoir un lien de réinitialisation.',
                    style: ReaTextStyles.bodyMedium
                        .copyWith(color: const Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 24),
                  ReaTextField(
                    label: 'Adresse e-mail',
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 24),
                  ReaButton(
                    text: 'Envoyer le lien',
                    isLoading: _isLoading,
                    onPressed: _send,
                  ),
                ],
              ),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('✅', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          const Text('E-mail envoyé !', style: ReaTextStyles.h3),
          const SizedBox(height: 8),
          Text(
            'Vérifiez votre boîte mail et suivez le lien pour réinitialiser votre mot de passe.',
            style: ReaTextStyles.bodyMedium
                .copyWith(color: const Color(0xFF6B7280)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
