/// Testable helpers for Selah web release hygiene.
///
/// [tool/release.dart] is the CLI. Keep version parsing, changelog edits,
/// hosting-target guards, and argument planning here so `flutter test` can
/// cover them without deploying.
library;

import 'dart:convert';

/// Firebase project that owns both hosting sites.
const firebaseProjectId = 'selahwordapp';

/// Preview hosting site. `hosting:pre` must map only to this site.
const previewHostingSite = 'selahword-pre';

/// Production hosting site. `hosting:prod` must map only to this site.
const productionHostingSite = 'selahword';

/// Named Hosting deploy target for preview.
const previewHostingTarget = 'pre';

/// Named Hosting deploy target for production.
const productionHostingTarget = 'prod';

/// Environment variable names forwarded to `flutter build web` as dart-defines.
const releaseDartDefineKeys = <String>[
  'API_BIBLE_KEY',
  'APTABASE_KEY',
  'POSTHOG_KEY',
  'ESV_API_KEY',
];

/// Hardcoded player subtitle that must stay aligned with `pubspec.yaml`.
const appHeaderVersionPrefix = 'Scripture Audio Meditation v';

/// Player source that currently pins the marketing version in the header.
const appHeaderSourcePath = 'lib/src/features/meditation/presentation/chapter_player_screen.dart';

/// Parsed `X.Y.Z+N` application version.
class AppVersion implements Comparable<AppVersion> {
  /// Creates a version. [build] is the integer after `+`.
  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    required this.build,
  });

  /// SemVer major.
  final int major;

  /// SemVer minor.
  final int minor;

  /// SemVer patch.
  final int patch;

  /// Monotonic build number used by Flutter (`+N`).
  final int build;

  /// `X.Y.Z` without the build suffix.
  String get name => '$major.$minor.$patch';

  /// `X.Y.Z+N` as stored in `pubspec.yaml`.
  String get pubspec => '$name+$build';

  @override
  int compareTo(AppVersion other) {
    final nameCompare = _compareName(other);
    if (nameCompare != 0) return nameCompare;
    return build.compareTo(other.build);
  }

  int _compareName(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      major == other.major &&
      minor == other.minor &&
      patch == other.patch &&
      build == other.build;

  @override
  int get hashCode => Object.hash(major, minor, patch, build);

  @override
  String toString() => pubspec;
}

/// How `--bump` advances [AppVersion].
enum VersionBumpLevel {
  /// Increment patch and the build number. Default for every deploy.
  patch,

  /// Increment minor, reset patch, and increment the build number.
  minor,

  /// Increment major, reset minor and patch, and increment the build number.
  major,

  /// Keep `X.Y.Z` and increment only the build number.
  build,
}

/// Hosting destination for a release.
enum ReleaseTarget {
  /// Preview site `selahword-pre`. Default.
  pre,

  /// Production site `selahword`. Requires `--confirm-prod`.
  prod,
}

/// Parsed CLI flags for `tool/release.dart`.
class ReleaseOptions {
  /// Creates options. Production deploys still need [confirmProd].
  const ReleaseOptions({
    this.dryRun = false,
    this.bumpOnly = false,
    this.bump = VersionBumpLevel.patch,
    this.minBuild,
    this.target = ReleaseTarget.pre,
    this.confirmProd = false,
    this.note,
    this.notesFile,
    this.help = false,
  });

  /// Print the plan and diffs. Do not write files or deploy.
  final bool dryRun;

  /// Write `pubspec.yaml` and `CHANGELOG.md` only.
  final bool bumpOnly;

  /// Version increment applied before a deploy or bump-only run.
  final VersionBumpLevel bump;

  /// When set, the new build number is at least this value.
  final int? minBuild;

  /// Preview by default. Production is opt-in.
  final ReleaseTarget target;

  /// Required together with `--target prod`.
  final bool confirmProd;

  /// Inline changelog bullets.
  final String? note;

  /// Path to a markdown notes file.
  final String? notesFile;

  /// Print usage and exit.
  final bool help;
}

/// Planned file edits and commands for one release invocation.
class ReleasePlan {
  /// Creates a plan from the current tree and parsed flags.
  const ReleasePlan({
    required this.options,
    required this.currentVersion,
    required this.nextVersion,
    required this.nextPubspec,
    required this.nextChangelog,
    required this.changelogSection,
    required this.deployTarget,
    required this.hostingSite,
    required this.commands,
  });

  /// Flags that produced this plan.
  final ReleaseOptions options;

  /// Version currently in `pubspec.yaml`.
  final AppVersion currentVersion;

  /// Version after `--bump` and `--min-build`.
  final AppVersion nextVersion;

  /// Full `pubspec.yaml` contents after the bump.
  final String nextPubspec;

  /// Full `CHANGELOG.md` contents after prepending the new section.
  final String nextChangelog;

  /// Markdown section that will be inserted.
  final String changelogSection;

  /// `pre` or `prod`.
  final String deployTarget;

  /// Firebase Hosting site id for [deployTarget].
  final String hostingSite;

  /// Shell-equivalent commands the CLI will run, in order.
  final List<String> commands;
}

/// Thrown when flags or repo state make a release unsafe.
class ReleaseException implements Exception {
  /// Creates an error with a user-facing [message].
  const ReleaseException(this.message);

  /// Why the release was refused.
  final String message;

  @override
  String toString() => message;
}

final _pubspecVersionPattern = RegExp(
  r'^version:\s*([0-9]+)\.([0-9]+)\.([0-9]+)\+([0-9]+)\s*$',
  multiLine: true,
);

final _semverBuildPattern = RegExp(r'^([0-9]+)\.([0-9]+)\.([0-9]+)\+([0-9]+)$');

final _changelogHeadingPattern = RegExp(
  r'^## \[([0-9]+\.[0-9]+\.[0-9]+(?:\+[0-9]+)?)\]',
  multiLine: true,
);

/// Parses `X.Y.Z+N`. Throws [FormatException] when the string is not that shape.
AppVersion parseAppVersion(String raw) {
  final match = _semverBuildPattern.firstMatch(raw.trim());
  if (match == null) {
    throw FormatException('Expected version X.Y.Z+N, got "$raw".');
  }
  return AppVersion(
    major: int.parse(match.group(1)!),
    minor: int.parse(match.group(2)!),
    patch: int.parse(match.group(3)!),
    build: int.parse(match.group(4)!),
  );
}

/// Reads `version: X.Y.Z+N` from [pubspecYaml].
AppVersion parsePubspecVersion(String pubspecYaml) {
  final match = _pubspecVersionPattern.firstMatch(pubspecYaml);
  if (match == null) {
    throw const FormatException('pubspec.yaml is missing version: X.Y.Z+N.');
  }
  return AppVersion(
    major: int.parse(match.group(1)!),
    minor: int.parse(match.group(2)!),
    patch: int.parse(match.group(3)!),
    build: int.parse(match.group(4)!),
  );
}

/// Returns [pubspecYaml] with `version:` set to [version].
String writePubspecVersion(String pubspecYaml, AppVersion version) {
  if (!_pubspecVersionPattern.hasMatch(pubspecYaml)) {
    throw const FormatException('pubspec.yaml is missing version: X.Y.Z+N.');
  }
  return pubspecYaml.replaceFirst(_pubspecVersionPattern, 'version: ${version.pubspec}');
}

/// Rewrites the player header subtitle to [version]'s `X.Y.Z` name.
String rewriteAppHeaderVersion(String source, AppVersion version) {
  final pattern = RegExp('${RegExp.escape(appHeaderVersionPrefix)}[0-9]+\\.[0-9]+\\.[0-9]+');
  if (!pattern.hasMatch(source)) {
    throw ReleaseException(
      'Could not find "$appHeaderVersionPrefix<X.Y.Z>" in $appHeaderSourcePath.',
    );
  }
  return source.replaceAll(pattern, '$appHeaderVersionPrefix${version.name}');
}

/// Hides `--dart-define` values so failed-command errors cannot leak secrets.
List<String> redactCommandArgs(List<String> arguments) {
  return [
    for (final argument in arguments)
      if (argument.startsWith('--dart-define=')) _redactDartDefine(argument) else argument,
  ];
}

String _redactDartDefine(String argument) {
  final separator = argument.indexOf('=', '--dart-define='.length);
  if (separator == -1) return '--dart-define=<hidden>';
  return '${argument.substring(0, separator)}=<hidden>';
}

/// Advances [current] by [level], always incrementing the build number.
///
/// When [minBuild] is set, the resulting build is at least that value so it can
/// be kept strictly greater than a live environment's build.
AppVersion bumpVersion(AppVersion current, VersionBumpLevel level, {int? minBuild}) {
  var major = current.major;
  var minor = current.minor;
  var patch = current.patch;
  switch (level) {
    case VersionBumpLevel.patch:
      patch += 1;
    case VersionBumpLevel.minor:
      minor += 1;
      patch = 0;
    case VersionBumpLevel.major:
      major += 1;
      minor = 0;
      patch = 0;
    case VersionBumpLevel.build:
      break;
  }
  var build = current.build + 1;
  if (minBuild != null && build < minBuild) {
    build = minBuild;
  }
  if (build <= current.build) {
    throw ReleaseException(
      'Build number $build is not greater than current build ${current.build}.',
    );
  }
  return AppVersion(major: major, minor: minor, patch: patch, build: build);
}

/// Parses `--bump` values. Unknown levels throw [ReleaseException].
VersionBumpLevel parseBumpLevel(String raw) {
  switch (raw) {
    case 'patch':
      return VersionBumpLevel.patch;
    case 'minor':
      return VersionBumpLevel.minor;
    case 'major':
      return VersionBumpLevel.major;
    case 'build':
      return VersionBumpLevel.build;
    default:
      throw ReleaseException('Unknown --bump "$raw". Use patch, minor, major, or build.');
  }
}

/// Parses `tool/release.dart` arguments.
ReleaseOptions parseReleaseArgs(List<String> args) {
  var dryRun = false;
  var bumpOnly = false;
  var bump = VersionBumpLevel.patch;
  int? minBuild;
  var target = ReleaseTarget.pre;
  var confirmProd = false;
  String? note;
  String? notesFile;
  var help = false;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    String takeValue(String flag) {
      if (i + 1 >= args.length) {
        throw ReleaseException('Missing value for $flag.');
      }
      i += 1;
      return args[i];
    }

    switch (arg) {
      case '--help':
      case '-h':
        help = true;
      case '--dry-run':
        dryRun = true;
      case '--bump-only':
        bumpOnly = true;
      case '--confirm-prod':
        confirmProd = true;
      case '--bump':
        bump = parseBumpLevel(takeValue('--bump'));
      case '--min-build':
        final raw = takeValue('--min-build');
        final parsed = int.tryParse(raw);
        if (parsed == null || parsed < 0) {
          throw ReleaseException('--min-build must be a non-negative integer, got "$raw".');
        }
        minBuild = parsed;
      case '--target':
        final raw = takeValue('--target');
        switch (raw) {
          case 'pre':
            target = ReleaseTarget.pre;
          case 'prod':
            target = ReleaseTarget.prod;
          default:
            throw ReleaseException('Unknown --target "$raw". Use pre or prod.');
        }
      case '--note':
        note = takeValue('--note');
      case '--notes-file':
        notesFile = takeValue('--notes-file');
      default:
        if (arg.startsWith('--bump=')) {
          bump = parseBumpLevel(arg.substring('--bump='.length));
        } else if (arg.startsWith('--min-build=')) {
          final raw = arg.substring('--min-build='.length);
          final parsed = int.tryParse(raw);
          if (parsed == null || parsed < 0) {
            throw ReleaseException('--min-build must be a non-negative integer, got "$raw".');
          }
          minBuild = parsed;
        } else if (arg.startsWith('--target=')) {
          final raw = arg.substring('--target='.length);
          switch (raw) {
            case 'pre':
              target = ReleaseTarget.pre;
            case 'prod':
              target = ReleaseTarget.prod;
            default:
              throw ReleaseException('Unknown --target "$raw". Use pre or prod.');
          }
        } else if (arg.startsWith('--note=')) {
          note = arg.substring('--note='.length);
        } else if (arg.startsWith('--notes-file=')) {
          notesFile = arg.substring('--notes-file='.length);
        } else {
          throw ReleaseException('Unknown argument "$arg". Pass --help for usage.');
        }
    }
  }

  return ReleaseOptions(
    dryRun: dryRun,
    bumpOnly: bumpOnly,
    bump: bump,
    minBuild: minBuild,
    target: target,
    confirmProd: confirmProd,
    note: note,
    notesFile: notesFile,
    help: help,
  );
}

/// Refuses a production deploy unless `--confirm-prod` is also present.
void assertProdConfirmed(ReleaseOptions options) {
  if (options.target == ReleaseTarget.prod && !options.confirmProd) {
    throw const ReleaseException(
      'Refusing --target prod without --confirm-prod. '
      'Preview is the default: dart run tool/release.dart --target pre. '
      'Production requires: dart run tool/release.dart --target prod --confirm-prod.',
    );
  }
}

/// Latest Keep a Changelog version heading, or null when none exists.
String? latestChangelogVersion(String changelog) {
  return _changelogHeadingPattern.firstMatch(changelog)?.group(1);
}

/// Builds a dated changelog section for [version].
String buildChangelogSection({
  required AppVersion version,
  required String date,
  required String notes,
}) {
  final body = notes.trim().isEmpty ? '- Release $version.' : notes.trim();
  return '## [${version.pubspec}] - $date\n\n$body\n';
}

/// Inserts [section] above the newest `## [` heading, after the intro `---`.
String prependChangelog(String changelog, String section) {
  final heading = _changelogHeadingPattern.firstMatch(changelog);
  final insertion = '${section.trimRight()}\n\n---\n\n';
  if (heading == null) {
    final trimmed = changelog.trimRight();
    return '$trimmed\n\n$insertion';
  }
  return changelog.replaceRange(heading.start, heading.start, insertion);
}

/// Turns git subject lines into Keep a Changelog bullets.
String notesFromGitSubjects(List<String> subjects) {
  final bullets = subjects
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .map((line) => line.startsWith('- ') ? line : '- $line')
      .toList();
  if (bullets.isEmpty) {
    return '### Changed\n- Maintenance release.';
  }
  return '### Changed\n${bullets.join('\n')}';
}

/// Formats `--note` text as changelog markdown.
String notesFromFlag(String note) {
  final trimmed = note.trim();
  if (trimmed.startsWith('#')) return trimmed;
  final lines = trimmed.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty);
  return lines.map((line) => line.startsWith('- ') ? line : '- $line').join('\n');
}

/// Reads Hosting target -> site ids from `.firebaserc` JSON.
Map<String, List<String>> parseFirebaseHostingTargets(String firebasercJson) {
  final decoded = jsonDecode(firebasercJson);
  if (decoded is! Map<String, dynamic>) {
    throw const ReleaseException('.firebaserc must be a JSON object.');
  }
  final targets = decoded['targets'];
  if (targets is! Map) {
    throw const ReleaseException('.firebaserc is missing hosting targets.');
  }
  final project = targets[firebaseProjectId];
  if (project is! Map) {
    throw ReleaseException('.firebaserc is missing targets.$firebaseProjectId.');
  }
  final hosting = project['hosting'];
  if (hosting is! Map) {
    throw const ReleaseException('.firebaserc is missing hosting target mappings.');
  }
  final mapped = <String, List<String>>{};
  hosting.forEach((key, value) {
    if (value is List) {
      mapped[key.toString()] = value.map((site) => site.toString()).toList();
    }
  });
  return mapped;
}

/// Ensures `pre` maps only to `selahword-pre` and `prod` maps only to `selahword`.
void assertHostingTargets(Map<String, List<String>> targets) {
  final pre = targets[previewHostingTarget];
  final prod = targets[productionHostingTarget];
  if (pre == null || pre.length != 1 || pre.single != previewHostingSite) {
    throw ReleaseException(
      'Hosting target "$previewHostingTarget" must map only to $previewHostingSite, got $pre.',
    );
  }
  if (prod == null || prod.length != 1 || prod.single != productionHostingSite) {
    throw ReleaseException(
      'Hosting target "$productionHostingTarget" must map only to $productionHostingSite, '
      'got $prod.',
    );
  }
  if (pre.contains(productionHostingSite)) {
    throw const ReleaseException('Preview target must never include production site selahword.');
  }
}

/// Reads `firebase.json` hosting targets. A single untargeted object is rejected.
List<String> parseFirebaseJsonHostingTargets(String firebaseJson) {
  final decoded = jsonDecode(firebaseJson);
  if (decoded is! Map<String, dynamic>) {
    throw const ReleaseException('firebase.json must be a JSON object.');
  }
  final hosting = decoded['hosting'];
  if (hosting is! List) {
    throw const ReleaseException(
      'firebase.json hosting must be an array of named targets so a bare preview '
      'deploy cannot publish production site selahword.',
    );
  }
  final names = <String>[];
  for (final entry in hosting) {
    if (entry is! Map || entry['target'] is! String) {
      throw const ReleaseException('Each firebase.json hosting entry needs a "target".');
    }
    names.add(entry['target'] as String);
  }
  return names;
}

/// Confirms `firebase.json` declares both `pre` and `prod` and no default site.
void assertFirebaseJsonTargets(String firebaseJson) {
  final names = parseFirebaseJsonHostingTargets(firebaseJson);
  if (!names.contains(previewHostingTarget) || !names.contains(productionHostingTarget)) {
    throw ReleaseException(
      'firebase.json must declare hosting targets '
      '"$previewHostingTarget" and "$productionHostingTarget", got $names.',
    );
  }
}

/// True when `build/web/version.json` matches [version].
bool versionJsonMatches(String versionJson, AppVersion version) {
  final decoded = jsonDecode(versionJson);
  if (decoded is! Map) return false;
  final name = decoded['version']?.toString();
  final build = decoded['build_number']?.toString();
  return name == version.name && build == '${version.build}';
}

/// `firebase deploy` arguments for [target]. Never uses bare `--only hosting`.
List<String> firebaseDeployArgs(ReleaseTarget target) {
  final hostingTarget = target == ReleaseTarget.prod
      ? productionHostingTarget
      : previewHostingTarget;
  return ['deploy', '--only', 'hosting:$hostingTarget', '--project', firebaseProjectId];
}

/// Site id that [target] is allowed to publish.
String hostingSiteFor(ReleaseTarget target) {
  return target == ReleaseTarget.prod ? productionHostingSite : previewHostingSite;
}

/// CLI usage text.
String releaseUsage() {
  return '''
Selah web release hygiene.

Preview is the default. Production never runs unless --confirm-prod is also passed.

Usage:
  dart run tool/release.dart [options]

Options:
  --bump patch|minor|major|build   Version increment (default: patch, build always +1)
  --min-build <int>                Floor for the new build number
  --bump-only                      Write pubspec.yaml and CHANGELOG.md only
  --dry-run                        Print planned actions and diffs; write nothing
  --target pre|prod                Hosting target (default: pre)
  --confirm-prod                   Required with --target prod
  --note <text>                    Changelog notes
  --notes-file <path>              Changelog notes from a markdown file
  --help                           Show this help
''';
}

/// Builds the release plan from repo files and flags.
ReleasePlan planRelease({
  required ReleaseOptions options,
  required String pubspecYaml,
  required String changelog,
  required String firebasercJson,
  required String firebaseJson,
  required String date,
  required String notes,
}) {
  assertProdConfirmed(options);
  assertHostingTargets(parseFirebaseHostingTargets(firebasercJson));
  assertFirebaseJsonTargets(firebaseJson);

  final current = parsePubspecVersion(pubspecYaml);
  final next = bumpVersion(current, options.bump, minBuild: options.minBuild);
  final nextPubspec = writePubspecVersion(pubspecYaml, next);
  final section = buildChangelogSection(version: next, date: date, notes: notes);
  final nextChangelog = prependChangelog(changelog, section);
  final site = hostingSiteFor(options.target);
  final deployTarget = options.target == ReleaseTarget.prod
      ? productionHostingTarget
      : previewHostingTarget;

  final commands = <String>[
    'write pubspec.yaml version: ${next.pubspec}',
    'prepend CHANGELOG.md ## [${next.pubspec}] - $date',
    'update $appHeaderSourcePath header to ${next.name}',
  ];
  if (!options.bumpOnly) {
    commands.addAll([
      'dart run tool/secret_scan.dart',
      'flutter analyze',
      'flutter test',
      'flutter build web --release',
      'verify build/web/version.json matches ${next.pubspec}',
      'verify hosting target $deployTarget maps only to $site',
      'firebase ${firebaseDeployArgs(options.target).join(' ')}',
    ]);
  }

  return ReleasePlan(
    options: options,
    currentVersion: current,
    nextVersion: next,
    nextPubspec: nextPubspec,
    nextChangelog: nextChangelog,
    changelogSection: section,
    deployTarget: deployTarget,
    hostingSite: site,
    commands: commands,
  );
}

/// Minimal unified diff for dry-run output.
///
/// Shared prefix and suffix lines are omitted so a changelog prepend stays
/// readable instead of marking every later line as changed.
String unifiedDiff({required String path, required String before, required String after}) {
  if (before == after) return '--- $path\n+++ $path\n(no changes)\n';
  final beforeLines = before.split('\n');
  final afterLines = after.split('\n');
  var prefix = 0;
  while (prefix < beforeLines.length &&
      prefix < afterLines.length &&
      beforeLines[prefix] == afterLines[prefix]) {
    prefix += 1;
  }
  var suffix = 0;
  while (suffix < beforeLines.length - prefix &&
      suffix < afterLines.length - prefix &&
      beforeLines[beforeLines.length - 1 - suffix] == afterLines[afterLines.length - 1 - suffix]) {
    suffix += 1;
  }
  final buffer = StringBuffer('--- $path\n+++ $path\n');
  for (var i = prefix; i < beforeLines.length - suffix; i++) {
    buffer.writeln('-${beforeLines[i]}');
  }
  for (var i = prefix; i < afterLines.length - suffix; i++) {
    buffer.writeln('+${afterLines[i]}');
  }
  return buffer.toString();
}

/// Human-readable dry-run report.
String formatDryRun(ReleasePlan plan, {required String pubspecYaml, required String changelog}) {
  final buffer = StringBuffer()
    ..writeln('dry-run: no files will be written and nothing will be deployed')
    ..writeln('current version: ${plan.currentVersion.pubspec}')
    ..writeln('next version:    ${plan.nextVersion.pubspec}')
    ..writeln('target:          ${plan.deployTarget} (${plan.hostingSite})')
    ..writeln('bump-only:       ${plan.options.bumpOnly}')
    ..writeln('planned actions:');
  for (final command in plan.commands) {
    buffer.writeln('  - $command');
  }
  buffer
    ..writeln()
    ..writeln(unifiedDiff(path: 'pubspec.yaml', before: pubspecYaml, after: plan.nextPubspec))
    ..writeln(unifiedDiff(path: 'CHANGELOG.md', before: changelog, after: plan.nextChangelog));
  return buffer.toString();
}

/// dart-define flags for keys present in [environment]. Values are not logged.
List<String> dartDefineArgs(Map<String, String> environment) {
  final args = <String>[];
  for (final key in releaseDartDefineKeys) {
    final value = environment[key];
    if (value != null && value.isNotEmpty && value != 'REDACTED') {
      args.add('--dart-define=$key=$value');
    }
  }
  return args;
}

/// Log-safe build command. Secret values are replaced with `<hidden>`.
String describeWebBuild(List<String> dartDefines) {
  final hidden = dartDefines.map((define) {
    final eq = define.indexOf('=');
    if (eq == -1) return define;
    return '${define.substring(0, eq)}=<hidden>';
  });
  return ['flutter', 'build', 'web', '--release', ...hidden].join(' ');
}
