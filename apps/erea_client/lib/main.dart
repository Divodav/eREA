import 'package:erea_mobile/erea_mobile.dart';

import 'firebase_options.dart';

Future<void> main() => startErea(
  Product.client,
  firebaseOptions: DefaultFirebaseOptions.currentPlatform,
);
