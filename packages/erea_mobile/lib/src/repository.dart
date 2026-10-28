import 'dart:async';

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
    dynamic query = db.from(table).select();
    if (field != null) query = query.eq(field, value);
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
