import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:erea_mobile/src/core/form_draft.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('un brouillon est enregistré, relu puis effacé', () async {
    SharedPreferences.setMockInitialValues({});
    final draft = FormDraft('services', 'pro-1');

    expect(await draft.read(), isNull);
    draft.schedule(
      () => {
        'selected': ['nails'],
        'prices': {'nails': '15000'},
      },
    );
    await Future<void>.delayed(const Duration(milliseconds: 700));

    final saved = await draft.read();
    expect(saved?['selected'], ['nails']);
    expect((saved?['prices'] as Map)['nails'], '15000');

    // Un autre compte sur le même téléphone ne voit pas ce brouillon.
    expect(await FormDraft('services', 'pro-2').read(), isNull);

    await draft.clear();
    expect(await draft.read(), isNull);
  });
}
