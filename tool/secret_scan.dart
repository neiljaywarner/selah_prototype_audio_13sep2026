import 'dart:io';

/// Finding produced when a potential leaked credential is detected.
class SecretFinding {
  const SecretFinding({
    required this.path,
    required this.lineNumber,
    required this.rule,
    required this.maskedMatch,
  });

  final String path;
  final int lineNumber;
  final String rule;
  final String maskedMatch;

  @override
  String toString() => '$path:$lineNumber [$rule] $maskedMatch';
}

final List<({String name, RegExp pattern})> _rules = [
  (
    name: 'github_pat',
    pattern: RegExp(r'\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{16,}\b'),
  ),
  (
    name: 'github_fine_pat',
    pattern: RegExp(r'\bgithub_pat_[A-Za-z0-9_]{20,}\b'),
  ),
  (name: 'bearer_literal', pattern: RegExp(r'Bearer\s+[A-Za-z0-9_\-\.]{20,}')),
  (
    name: 'secret_dart_define_default',
    pattern: RegExp(
      r'''String\.fromEnvironment\(\s*['"](?:API_BIBLE_KEY|ESV_API_KEY|GITHUB_FEEDBACK_TOKEN|DOORBELL_API_KEY|YVP_APP_KEY)['"]\s*,\s*defaultValue:\s*['"](?!REDACTED['"]|['"])([^'"]{6,})['"]''',
    ),
  ),
];

final Set<String> _scannedExtensions = {
  '.dart',
  '.js',
  '.mjs',
  '.html',
  '.json',
  '.yaml',
  '.yml',
  '.xml',
  '.properties',
  '.env',
};

String maskSecret(String value) {
  final trimmed = value.trim();
  if (trimmed.length <= 6) return '***';
  return '${trimmed.substring(0, 6)}***';
}

/// Scans [roots] (files or directories) and returns masked credential findings.
List<SecretFinding> scanPathsForSecrets(Iterable<String> roots) {
  final findings = <SecretFinding>[];
  for (final rootPath in roots) {
    final type = FileSystemEntity.typeSync(rootPath);
    if (type == FileSystemEntityType.notFound) continue;
    final files = switch (type) {
      FileSystemEntityType.file => [File(rootPath)],
      FileSystemEntityType.directory =>
        Directory(rootPath)
            .listSync(recursive: true, followLinks: false)
            .whereType<File>()
            .where(_shouldScanFile)
            .toList(),
      _ => <File>[],
    };
    for (final file in files) {
      findings.addAll(scanFileForSecrets(file));
    }
  }
  return findings;
}

bool _shouldScanFile(File file) {
  final name = file.uri.pathSegments.isEmpty
      ? file.path
      : file.uri.pathSegments.last;
  return _scannedExtensions.any((ext) => name.endsWith(ext));
}

List<SecretFinding> scanFileForSecrets(File file) {
  String content;
  try {
    content = file.readAsStringSync();
  } catch (_) {
    return const [];
  }
  final findings = <SecretFinding>[];
  final lines = content.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    for (final rule in _rules) {
      for (final match in rule.pattern.allMatches(line)) {
        final raw =
            (match.groupCount >= 1 ? match.group(1) : match.group(0)) ?? '';
        findings.add(
          SecretFinding(
            path: file.path,
            lineNumber: i + 1,
            rule: rule.name,
            maskedMatch: maskSecret(raw),
          ),
        );
      }
    }
  }
  return findings;
}

void main(List<String> args) {
  final targets = args.isNotEmpty ? args : const ['lib', 'web', 'build/web'];
  final findings = scanPathsForSecrets(targets);
  if (findings.isEmpty) {
    stdout.writeln('secret_scan: clean (${targets.join(', ')})');
    exit(0);
  }
  stderr.writeln(
    'secret_scan: ${findings.length} potential secret(s) detected:',
  );
  for (final finding in findings) {
    stderr.writeln('  $finding');
  }
  exit(1);
}
