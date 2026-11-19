import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import 'domain.dart';

class EreaRepository {
  final SupabaseClient db;
  EreaRepository(this.db);
  String get uid => db.auth.currentUser!.id;
  Future<dynamic> rpc(String name, [Json parameters = const {}]) =>
      db.rpc(name, params: parameters).timeout(const Duration(seconds: 15));
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async {
    final columns = table == 'app_settings'
        ? 'id,commission_rate,minimum_cdf,km_cdf,penalty_cdf,night_multiplier,night_start,night_end,radius_km,offer_seconds,search_seconds,grace_seconds,presence_seconds,support_phone,maintenance_message,promo_live_enabled,updated_at'
        : '*';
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

  Future<List<Json>> history({
    int offset = 0,
    int size = 25,
    String? status,
  }) async {
    dynamic query = db.from('orders').select();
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
    await db.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        )
        .timeout(const Duration(seconds: 15));
    return path;
  }

  String avatar(String path) => db.storage.from('avatars').getPublicUrl(path);
  String salonPhoto(String path) => db.storage.from('salons').getPublicUrl(path);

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
