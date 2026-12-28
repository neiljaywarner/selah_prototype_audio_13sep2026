import 'package:flutter_test/flutter_test.dart';

import 'the_app_is_open_signed_out.dart';

/// Usage: the Selah player screen is rendered with no stored Focus Mode
Future<void> theSelahPlayerScreenIsRenderedWithNoStoredFocusMode(WidgetTester tester) async {
  await theAppIsOpenSignedOut(tester);
}
