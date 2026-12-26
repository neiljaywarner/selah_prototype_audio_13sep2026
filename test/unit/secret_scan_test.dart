import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/secret_scan.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('selah_secret_scan_');
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('reports no findings for empty and REDACTED defaults', () {
    final file = File('${tempDir.path}/clean.dart')
      ..writeAsStringSync(
        "const a = String.fromEnvironment('GITHUB_FEEDBACK_TOKEN', defaultValue: '');\n"
        "const b = String.fromEnvironment('ESV_API_KEY', defaultValue: 'REDACTED');\n",
      );
    expect(scanPathsForSecrets([file.path]), isEmpty);
  });

  test('flags synthetic GitHub PAT and masks output', () {
    final fakePat = 'ghp_${'A1b2C3d4E5f6G7h8I9j0'}';
    final file = File('${tempDir.path}/bundle.js')
      ..writeAsStringSync('var token = "$fakePat";\n');

    final findings = scanPathsForSecrets([file.path]);
    expect(findings, hasLength(1));
    expect(findings.single.rule, 'github_pat');
    expect(findings.single.maskedMatch, 'ghp_A1***');
    expect(findings.single.toString(), isNot(contains(fakePat)));
  });

  test('flags non-empty secret dart-define defaults', () {
    final file = File('${tempDir.path}/api.dart')
      ..writeAsStringSync(
        "const k = String.fromEnvironment('YVP_APP_KEY', defaultValue: 'fake_live_key_123456');\n",
      );

    final findings = scanPathsForSecrets([file.path]);
    expect(findings, hasLength(1));
    expect(findings.single.rule, 'secret_dart_define_default');
    expect(findings.single.maskedMatch, 'fake_l***');
  });
}
