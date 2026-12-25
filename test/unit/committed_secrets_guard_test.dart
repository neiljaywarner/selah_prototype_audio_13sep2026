import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const scannerPath = 'scripts/check_no_secrets.py';
  const examplePath = 'dart_defines.example.json';
  const workflowPath = '.github/workflows/secret_scan.yml';

  test('secret scanner self-test catches a synthetic GitHub token', () {
    final scanner = File(scannerPath);
    expect(scanner.existsSync(), isTrue, reason: scannerPath);

    final result = Process.runSync('python3', [scannerPath, '--self-test']);
    expect(
      result.exitCode,
      0,
      reason: 'self-test failed:\n${result.stdout}\n${result.stderr}',
    );

    final output = '${result.stdout}\n${result.stderr}';
    expect(output.toLowerCase(), contains('self-test'));
    expect(_containsSecretShape(output), isFalse);
  });

  test('secret scanner passes cleanly on tracked repository files', () {
    final result = Process.runSync('python3', [scannerPath]);
    expect(
      result.exitCode,
      0,
      reason: 'repo scan failed:\n${result.stdout}\n${result.stderr}',
    );
    expect(_containsSecretShape('${result.stdout}\n${result.stderr}'), isFalse);
  });

  test(
    'dart-defines example uses placeholders and local file stays ignored',
    () {
      final example = File(examplePath);
      expect(example.existsSync(), isTrue, reason: examplePath);

      final decoded =
          jsonDecode(example.readAsStringSync()) as Map<String, dynamic>;
      expect(
        decoded.keys,
        containsAll(['API_BIBLE_KEY', 'APTABASE_KEY', 'ESV_API_KEY']),
      );
      for (final entry in decoded.entries) {
        final value = '${entry.value}';
        expect(value.startsWith('YOUR_'), isTrue, reason: entry.key);
        expect(_containsSecretShape(value), isFalse);
      }

      final gitignore = File('.gitignore').readAsStringSync();
      expect(gitignore, contains('dart_defines.local.json'));

      final launch = File('.vscode/launch.json').readAsStringSync();
      expect(launch, contains(r'${env:API_BIBLE_KEY}'));
      expect(launch, contains(r'${env:ESV_API_KEY}'));
      expect(_containsSecretShape(launch), isFalse);
    },
  );

  test('GitHub Actions runs the committed-secrets scanner', () {
    final workflow = File(workflowPath);
    expect(workflow.existsSync(), isTrue, reason: workflowPath);
    final yaml = workflow.readAsStringSync();
    expect(yaml, contains('scripts/check_no_secrets.py'));
    expect(yaml, contains('pull_request'));
  });
}

bool _containsSecretShape(String text) {
  return RegExp(
    r'ghp_[0-9A-Za-z]{36}|github_pat_[0-9A-Za-z_]{20,}|gho_[0-9A-Za-z]{36}|AIza[0-9A-Za-z\-_]{35}',
  ).hasMatch(text);
}
