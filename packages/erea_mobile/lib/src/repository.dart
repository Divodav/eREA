import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import 'domain.dart';

class EreaRepository {
  final SupabaseClient db;

  /// Application qui utilise ce dépôt. Un même compte peut être client et pro :
  /// chaque app ne lit que son côté des commandes et ses propres alertes.
  final Product? product;
  EreaRepository(this.db, {this.product});
  String get uid => db.auth.currentUser!.id;

  static const _columnsByTable = <String, String>{
    'profiles': 'id,role,full_name,phone_number,phone_verified_at,avatar_path,is_suspended,suspension_reason,deleted_at,created_at',
    'pro_profiles': 'id,verification_status,verification_reason,document_type,is_live,is_in_service,active_currency,heartbeat_at,system_score,updated_at',
    'app_settings': 'id,commission_rate,minimum_cdf,km_cdf,penalty_cdf,night_multiplier,night_start,night_end,radius_km,offer_seconds,search_seconds,grace_seconds,presence_seconds,support_phone,maintenance_message,promo_live_enabled,updated_at',
    'wallet_accounts': 'pro_id,currency,balance,updated_at',
    'pro_services': 'id,pro_id,service_type,currency,base_price,is_active',
    'service_tariffs': 'service_type,price_cdf,is_active,updated_at',
    'salons':
        'id,pro_id,name,address,lat,lng,photos,hours,share_opening,is_active',
    'pro_documents': 'id,pro_id,kind,object_path,created_at',
    'orders': 'id,quote_id,client_id,pro_id,service_type,travel_option,status,currency,base_price,distance_km,travel_price,night_surcharge,estimated_price,commission_rate,commission_amount,penalty_amount,settings_snapshot,salon_id,created_at,accepted_at,arrived_at,started_at,completed_at,cancelled_at,cancelled_by,cancel_reason,search_expires_at',
    'order_locations': 'order_id,origin_lat,origin_lng,address,landmark,pro_lat,pro_lng,pro_updated_at,client_lat,client_lng,client_updated_at,client_sharing',
    'dispatch_offers': 'id,order_id,pro_id,rank,service_type,travel_option,currency,amount,commission_rate,commission_amount,distance_km,approximate_lat,approximate_lng,status,offered_at,expires_at',
    'order_events': 'id,order_id,status,actor_id,detail,created_at',
    'wallet_transactions': 'id,pro_id,currency,amount,transaction_type,order_id,balance_after,justification,status,created_at',
    'recharge_requests': 'id,pro_id,idempotency_key,amount,currency,phone,operator,reference,flexpaie_reference,status,message,initiated_at,created_at,updated_at',
    'reviews':
        'id,order_id,client_id,pro_id,rating,comment,tags,status,created_at',
    'disputes': 'id,order_id,author_id,reason,description,attachments,status,assigned_to,resolution,created_at,resolved_at',
  };

  Future<dynamic> rpc(String name, [Json parameters = const {}]) =>
      db.rpc(name, params: parameters).timeout(const Duration(seconds: 15));
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async {
    final columns = _columnsByTable[table];
    if (columns == null) {
      throw ArgumentError.value(
        table,
        'table',
        'Ajoutez une projection explicite avant de lire cette table.',
      );
    }
    dynamic query = db.from(table).select(columns);
    if (field != null) query = query.eq(field, value);
    if (table == 'wallet_accounts' || table == 'pro_services') {
      query = query.eq('currency', 'CDF');
    }
    if ([
      'wallet_transactions',
      'recharge_requests',
      'reviews',
      'disputes',
      'order_events',
    ].contains(table)) {
      query = query.order('created_at', ascending: false);
    }
    final result = await query
        .limit(limit)
        .timeout(const Duration(seconds: 15));
    return (result as List).map((x) => Json.from(x as Map)).toList();
  }

  Future<Json?> own(String table) async {
    final result = await rows(table, field: 'id', value: uid, limit: 1);
    return result.firstOrNull;
  }

  Future<List<Json>> publishedReviewsPage({
    required int offset,
    int size = 100,
  }) async {
    if (offset < 0 || size < 1 || size > 100) {
      throw ArgumentError('Pagination des avis invalide.');
    }
    final result = await db
        .from('reviews')
        .select(_columnsByTable['reviews']!)
        .eq('pro_id', uid)
        .eq('status', 'published')
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .range(offset, offset + size - 1)
        .timeout(const Duration(seconds: 15));
    return (result as List).map((row) => Json.from(row as Map)).toList();
  }

  Future<List<Json>> history({
    int offset = 0,
    int size = 25,
    String? status,
  }) async {
    dynamic query = db.from('orders').select(_columnsByTable['orders']!);
    query = switch (product) {
      Product.client => query.eq('client_id', uid),
      Product.pro => query.eq('pro_id', uid),
      null => query.or('client_id.eq.$uid,pro_id.eq.$uid'),
    };
    if (status != null) query = query.eq('status', status);
    final result = await query
        .order('created_at', ascending: false)
        .range(offset, offset + size - 1)
        .timeout(const Duration(seconds: 15));
    return (result as List).map((v) => Json.from(v as Map)).toList();
  }

  Future<List<Json>> transactions({
    int offset = 0,
    int size = 50,
    String? type,
    String? status,
  }) async {
    final result = await rpc('pro_transaction_history', {
      'p_type': type,
      'p_status': status,
      'p_offset': offset,
      'p_limit': size,
    });
    return (result as List).map((v) => Json.from(v as Map)).toList();
  }

  Future<String?> upload(
    String bucket, {
    ImageSource source = ImageSource.gallery,
  }) async {
    final image = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 82,
    );
    if (image == null) return null;
    final bytes = await image.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024)
      throw StateError('Choisissez une image de moins de 10 Mo.');
    final path = '$uid/${const Uuid().v4()}.jpg';
    // Pièces KYC jusqu'à 10 Mo sur réseau mobile : délai proportionné à la
    // taille (20 s minimum, environ 50 Ko/s garantis).
    final seconds = (bytes.length / 50000).ceil().clamp(20, 240).toInt();
    await db.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        )
        .timeout(Duration(seconds: seconds));
    return path;
  }

  String avatar(String path) => db.storage.from('avatars').getPublicUrl(path);
  String salonPhoto(String path) =>
      db.storage.from('salons').getPublicUrl(path);

  /// Enregistre une photo de profil déjà recadrée en 1:1.
  /// Le bucket avatars est limité à 5 Mo et accepte JPEG/PNG/WebP.
  Future<String> uploadAvatarBytes(Uint8List bytes) async {
    if (bytes.isEmpty) throw StateError('La photo sélectionnée est vide.');
    if (bytes.length > 5 * 1024 * 1024) {
      throw StateError('La photo doit faire moins de 5 Mo.');
    }
    final meta = _imageMeta(bytes);
    final path = '$uid/${const Uuid().v4()}.${meta.extension}';
    await db.storage
        .from('avatars')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: meta.mimeType),
        )
        .timeout(const Duration(seconds: 20));
    return path;
  }

  ({String extension, String mimeType}) _imageMeta(Uint8List bytes) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return (extension: 'png', mimeType: 'image/png');
    }
    if (bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
      return (extension: 'jpg', mimeType: 'image/jpeg');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return (extension: 'webp', mimeType: 'image/webp');
    }
    throw StateError('Format de photo non pris en charge.');
  }

  Future<dynamic> edge(String name, Json body) async {
    final response = await db.functions
        .invoke(name, body: body)
        .timeout(const Duration(seconds: 15));
    final data = response.data;
    if (data is Map && data['error'] != null)
      throw StateError('${data['error']}');
    return data;
  }
}
