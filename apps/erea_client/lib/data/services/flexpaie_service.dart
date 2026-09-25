import 'package:dio/dio.dart';
import '../../domain/repositories/payment_repository.dart';
import '../../core/constants/app_constants.dart';

/// Implémentation Flexpaie du PaymentRepository.
///
/// IMPORTANT : Ne jamais appeler l'API Flexpaie directement depuis l'app mobile.
/// Toutes les requêtes passent par la Supabase Edge Function `flexpaie-pay`
/// qui détient la clé secrète marchande.
///
/// Architecture :
///   Flutter app → Supabase Edge Function → API Flexpaie
class FlexpaieService implements PaymentRepository {
  final Dio _dio;

  FlexpaieService()
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ));

  /// URL de la Edge Function Supabase qui proxie l'appel Flexpaie
  static const String _edgeFunctionUrl =
      '${AppConstants.supabaseUrl}/functions/v1/flexpaie-pay';

  @override
  Future<PaymentInitResult> initPayment({
    required String bookingId,
    required double amount,
    required String currency,
    required String description,
    required String clientEmail,
    required String clientPhone,
  }) async {
    try {
      final response = await _dio.post(
        _edgeFunctionUrl,
        data: {
          'booking_id': bookingId,
          'amount': amount,
          'currency': currency,
          'description': description,
          'client_email': clientEmail,
          'client_phone': clientPhone,
          'merchant_code': AppConstants.flexpaieMerchantCode,
          'callback_url': 'https://rea.app/payment/callback',
          'return_url': 'https://rea.app/payment/return',
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AppConstants.supabaseAnonKey}',
            'Content-Type': 'application/json',
          },
        ),
      );

      final data = response.data as Map<String, dynamic>;
      return PaymentInitResult(
        transactionId: data['transaction_id'] as String,
        paymentUrl: data['payment_url'] as String,
        status: data['status'] as String? ?? 'pending',
      );
    } on DioException catch (e) {
      throw PaymentException(
        'Impossible d\'initier le paiement : ${e.message}',
        code: e.response?.statusCode,
      );
    }
  }

  @override
  Future<PaymentStatus> checkStatus(String transactionId) async {
    try {
      final response = await _dio.get(
        '$_edgeFunctionUrl/status/$transactionId',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AppConstants.supabaseAnonKey}',
          },
        ),
      );

      final data = response.data as Map<String, dynamic>;
      return PaymentStatus(
        transactionId: transactionId,
        status: data['status'] as String,
        amount: (data['amount'] as num).toDouble(),
        updatedAt: DateTime.parse(data['updated_at'] as String),
      );
    } on DioException catch (e) {
      throw PaymentException(
        'Impossible de vérifier le statut : ${e.message}',
        code: e.response?.statusCode,
      );
    }
  }

  @override
  Future<bool> refund(String transactionId) async {
    try {
      final response = await _dio.post(
        '$_edgeFunctionUrl/refund',
        data: {'transaction_id': transactionId},
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AppConstants.supabaseAnonKey}',
            'Content-Type': 'application/json',
          },
        ),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

class PaymentException implements Exception {
  final String message;
  final int? code;
  const PaymentException(this.message, {this.code});

  @override
  String toString() => 'PaymentException: $message (code: $code)';
}
