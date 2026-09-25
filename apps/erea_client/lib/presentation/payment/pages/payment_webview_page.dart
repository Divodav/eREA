import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/theme/rea_colors.dart';
import '../../../core/theme/rea_text_styles.dart';
import '../../../core/widgets/rea_button.dart';
import '../../../data/services/flexpaie_service.dart';

/// Page de paiement Flexpaie via WebView.
///
/// Flux :
/// 1. L'app appelle la Supabase Edge Function → reçoit l'URL de paiement
/// 2. On ouvre la WebView sur cette URL
/// 3. Flexpaie redirige vers return_url ou callback_url après paiement
/// 4. On intercepte la redirection pour détecter succès / échec
class PaymentWebViewPage extends StatefulWidget {
  final String bookingId;
  final double amount;
  final String description;
  final String clientEmail;
  final String clientPhone;
  final void Function(String transactionId) onSuccess;
  final VoidCallback onFailure;

  const PaymentWebViewPage({
    super.key,
    required this.bookingId,
    required this.amount,
    required this.description,
    required this.clientEmail,
    required this.clientPhone,
    required this.onSuccess,
    required this.onFailure,
  });

  @override
  State<PaymentWebViewPage> createState() => _PaymentWebViewPageState();
}

class _PaymentWebViewPageState extends State<PaymentWebViewPage> {
  WebViewController? _controller;
  _PaymentPageState _state = _PaymentPageState.initializing;
  String? _errorMessage;
  double _loadingProgress = 0;

  @override
  void initState() {
    super.initState();
    _initPayment();
  }

  Future<void> _initPayment() async {
    try {
      final service = FlexpaieService();
      final result = await service.initPayment(
        bookingId: widget.bookingId,
        amount: widget.amount,
        currency: 'USD',
        description: widget.description,
        clientEmail: widget.clientEmail,
        clientPhone: widget.clientPhone,
      );

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(
          onProgress: (p) => setState(() => _loadingProgress = p / 100),
          onPageFinished: (_) => setState(() => _state = _PaymentPageState.loaded),
          onNavigationRequest: (req) {
            // Détecter le retour Flexpaie
            if (req.url.contains('payment/return') ||
                req.url.contains('rea.app/payment')) {
              if (req.url.contains('success') || req.url.contains('completed')) {
                widget.onSuccess(result.transactionId);
              } else {
                widget.onFailure();
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onWebResourceError: (_) {
            setState(() {
              _state = _PaymentPageState.error;
              _errorMessage = 'Erreur de chargement de la page de paiement.';
            });
          },
        ))
        ..loadRequest(Uri.parse(result.paymentUrl));

      setState(() {
        _controller = controller;
        _state = _PaymentPageState.loading;
      });
    } on PaymentException catch (e) {
      setState(() {
        _state = _PaymentPageState.error;
        _errorMessage = e.message;
      });
    } catch (e) {
      setState(() {
        _state = _PaymentPageState.error;
        _errorMessage = 'Une erreur inattendue s\'est produite.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.white,
      appBar: AppBar(
        title: const Text('Paiement sécurisé'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Annuler le paiement ?'),
                content: const Text(
                    'Votre réservation ne sera pas confirmée si vous annulez.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Continuer le paiement'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      widget.onFailure();
                    },
                    child: Text('Annuler',
                        style: TextStyle(color: ReaColors.error)),
                  ),
                ],
              ),
            );
          },
        ),
        bottom: _state == _PaymentPageState.loading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _loadingProgress,
                  backgroundColor: ReaColors.grey,
                  valueColor:
                      const AlwaysStoppedAnimation(ReaColors.yellow),
                ),
              )
            : null,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_state) {
      case _PaymentPageState.initializing:
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: ReaColors.yellow),
              SizedBox(height: 16),
              Text('Initialisation du paiement...',
                  style: ReaTextStyles.bodyMedium),
            ],
          ),
        );

      case _PaymentPageState.loading:
      case _PaymentPageState.loaded:
        return _controller != null
            ? WebViewWidget(controller: _controller!)
            : const SizedBox.shrink();

      case _PaymentPageState.error:
        return Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('❌', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 16),
              Text('Erreur de paiement', style: ReaTextStyles.h3),
              const SizedBox(height: 8),
              Text(
                _errorMessage ?? 'Une erreur s\'est produite.',
                style: ReaTextStyles.bodyMedium
                    .copyWith(color: const Color(0xFF6B7280)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ReaButton(
                text: 'Réessayer',
                onPressed: () {
                  setState(() => _state = _PaymentPageState.initializing);
                  _initPayment();
                },
              ),
              const SizedBox(height: 12),
              ReaButton(
                text: 'Annuler',
                style: ReaButtonStyle.tertiary,
                onPressed: widget.onFailure,
              ),
            ],
          ),
        );
    }
  }
}

enum _PaymentPageState { initializing, loading, loaded, error }
