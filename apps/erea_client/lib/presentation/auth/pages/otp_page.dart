import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:erea_ui/erea_ui.dart';
import '../../../core/widgets/rea_button.dart';
import '../bloc/auth_cubit.dart';
import '../bloc/auth_state.dart';
import '../../../core/router/app_router.dart';

class OtpPage extends StatefulWidget {
  final String email;
  const OtpPage({super.key, required this.email});

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otp => _controllers.map((c) => c.text).join();

  void _submit() {
    if (_otp.length < 6) return;
    context.read<AuthCubit>().verifyOtp(
          email: widget.email,
          token: _otp,
        );
  }

  void _onChanged(int index, String value) {
    if (value.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    if (_otp.length == 6) _submit();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          context.go(AppRoutes.home);
        }
        if (state is AuthError) {
          // Effacer les champs en cas d'erreur
          for (final c in _controllers) {
            c.clear();
          }
          _focusNodes.first.requestFocus();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: ReaColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;
        return Scaffold(
          backgroundColor: ReaColors.white,
          appBar: AppBar(
            backgroundColor: ReaColors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded),
              onPressed: () => context.pop(),
            ),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Text('Vérification', style: ReaTextStyles.h2),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      style: ReaTextStyles.bodyMedium
                          .copyWith(color: const Color(0xFF6B7280)),
                      children: [
                        const TextSpan(
                            text: 'Un code à 6 chiffres a été envoyé à '),
                        TextSpan(
                          text: widget.email,
                          style: ReaTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: ReaColors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Champs OTP
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (i) {
                      return SizedBox(
                        width: 48,
                        child: TextField(
                          controller: _controllers[i],
                          focusNode: _focusNodes[i],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 1,
                          style: ReaTextStyles.h3,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            counterText: '',
                            filled: true,
                            fillColor: ReaColors.grey,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: ReaColors.yellow, width: 2),
                            ),
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onChanged: (v) => _onChanged(i, v),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 32),
                  ReaButton(
                    text: 'Vérifier',
                    isLoading: isLoading,
                    onPressed: _otp.length == 6 && !isLoading ? _submit : null,
                  ),
                  const SizedBox(height: 24),

                  // Renvoyer le code
                  Center(
                    child: TextButton(
                      onPressed: isLoading
                          ? null
                          : () => context.read<AuthCubit>().signUp(
                                email: widget.email,
                                password: '',
                                firstName: '',
                                lastName: '',
                                phone: '',
                              ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Pas reçu ? ',
                              style: ReaTextStyles.bodySmall
                                  .copyWith(color: const Color(0xFF9CA3AF)),
                            ),
                            TextSpan(
                              text: 'Renvoyer le code',
                              style: ReaTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
