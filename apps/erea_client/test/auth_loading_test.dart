import 'dart:async';

import 'package:erea_mobile/src/common_pages.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuth extends Fake implements GoTrueClient {
  final signIn = Completer<AuthResponse>();

  @override
  Future<AuthResponse> signInWithPassword({
    String? email,
    String? phone,
    required String password,
    String? captchaToken,
  }) => signIn.future;
}

class _FakeSupabase extends Fake implements SupabaseClient {
  final fakeAuth = _FakeAuth();

  @override
  GoTrueClient get auth => fakeAuth;
}

class _Repo extends EreaRepository {
  _Repo(this.client) : super(client);
  final _FakeSupabase client;
}

void main() {
  testWidgets('seul le bouton de connexion choisi tourne', (tester) async {
    final client = _FakeSupabase();
    final controller = AppController(Product.client, _Repo(client));
    controller.emit(const AppState(ready: true, onboardingSeen: true));

    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: MaterialApp(theme: ReaTheme.light, home: const AuthPage()),
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'awa@example.com');
    await tester.enterText(fields.at(1), 'MotDePasse123');
    await tester.tap(find.text('Se connecter'));
    await tester.pump();

    final loadingButtons = tester
        .widgetList<ReaButton>(find.byType(ReaButton))
        .where((button) => button.isLoading)
        .toList();
    expect(loadingButtons, hasLength(1));

    final googleButton = tester.widget<ReaButton>(
      find.widgetWithText(ReaButton, 'Continuer avec Google'),
    );
    expect(googleButton.isLoading, isFalse);
    expect(googleButton.onPressed, isNull);

    client.fakeAuth.signIn.completeError(const AuthException('Erreur de test'));
    await tester.pumpAndSettle();

    final idlePasswordButton = tester.widget<ReaButton>(
      find.widgetWithText(ReaButton, 'Se connecter'),
    );
    expect(idlePasswordButton.isLoading, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
