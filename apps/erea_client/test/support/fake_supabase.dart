// ignore: depend_on_referenced_packages
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

/// Canal temps réel factice : chaque appel chaîné renvoie le canal.
class FakeRealtimeChannel extends Fake implements RealtimeChannel {
  @override
  dynamic noSuchMethod(Invocation invocation) => this;
}

/// Client Supabase factice qui accepte les abonnements temps réel des pages
/// (suivi de commande, accueil) sans réseau.
class FakeRealtimeSupabase extends Fake implements SupabaseClient {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #channel) return FakeRealtimeChannel();
    if (invocation.memberName == #removeChannel) return Future.value('ok');
    return super.noSuchMethod(invocation);
  }
}
