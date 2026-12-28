/// Selah web release CLI.
///
/// Preview (`selahword-pre`) is the default. Production (`selahword`) requires
/// `--target prod --confirm-prod`. `--dry-run` prints the plan without writing
/// files or deploying. `--bump-only` updates `pubspec.yaml` and `CHANGELOG.md`.
library;

import 'dart:io';

import 'release_support.dart';

Future<void> main(List<String> args) async {
  try {
    exitCode = await runRelease(args);
  } on ReleaseException catch (error) {
    stderr.writeln('release: $error');
    exitCode = 2;
  } on FormatException catch (error) {
    stderr.writeln('release: $error');
    exitCode = 2;
  }
}

/// Runs the release CLI. Returns a process exit code.
Future<int> runRelease(
  List<String> args, {
  Directory? projectRoot,
  Map<String, String>? environment,
  DateTime? now,
}) async {
  final options = parseReleaseArgs(args);
  if (options.help) {
    stdout.write(releaseUsage());
    return 0;
  }

  assertProdConfirmed(options);

  final root = projectRoot ?? Directory.current;
  final pubspecFile = File('${root.path}/pubspec.yaml');
  final changelogFile = File('${root.path}/CHANGELOG.md');
  final firebasercFile = File('${root.path}/.firebaserc');
  final firebaseJsonFile = File('${root.path}/firebase.json');

  final pubspecYaml = pubspecFile.readAsStringSync();
  final changelog = changelogFile.readAsStringSync();
  final notes = await _resolveNotes(options: options, changelog: changelog, root: root);
  final date = _isoDate(now ?? DateTime.now().toUtc());
  final plan = planRelease(
    options: options,
    pubspecYaml: pubspecYaml,
    changelog: changelog,
    firebasercJson: firebasercFile.readAsStringSync(),
    firebaseJson: firebaseJsonFile.readAsStringSync(),
    date: date,
    notes: notes,
  );

  if (options.dryRun) {
    stdout.write(formatDryRun(plan, pubspecYaml: pubspecYaml, changelog: changelog));
    return 0;
  }

  pubspecFile.writeAsStringSync(plan.nextPubspec);
  changelogFile.writeAsStringSync(plan.nextChangelog);
  _syncAppHeaderVersion(root, plan.nextVersion);
  stdout.writeln('release: bumped ${plan.currentVersion.pubspec} -> ${plan.nextVersion.pubspec}');

  if (options.bumpOnly) {
    stdout.writeln('release: --bump-only complete (no build, no deploy)');
    return 0;
  }

  await _runPreflight(root);
  await _buildWeb(root, environment ?? Platform.environment);
  _verifyVersionJson(root, plan.nextVersion);
  _verifyLiveTarget(root, options.target);

  stdout.writeln('release: deploying hosting:${plan.deployTarget} to ${plan.hostingSite}');
  await _runCommand(root, 'firebase', firebaseDeployArgs(options.target));
  stdout.writeln('release: deploy complete (${plan.hostingSite})');
  return 0;
}

Future<String> _resolveNotes({
  required ReleaseOptions options,
  required String changelog,
  required Directory root,
}) async {
  if (options.notesFile != null) {
    final file = File(
      options.notesFile!.startsWith('/') ? options.notesFile! : '${root.path}/${options.notesFile}',
    );
    if (!file.existsSync()) {
      throw ReleaseException('Notes file not found: ${options.notesFile}');
    }
    return file.readAsStringSync();
  }
  if (options.note != null && options.note!.trim().isNotEmpty) {
    return notesFromFlag(options.note!);
  }
  final subjects = await _gitSubjectsSinceLastChangelog(root, changelog);
  return notesFromGitSubjects(subjects);
}

Future<List<String>> _gitSubjectsSinceLastChangelog(Directory root, String changelog) async {
  final latest = latestChangelogVersion(changelog);
  final args = <String>['log', '--pretty=format:%s', '-n', '20'];
  if (latest != null) {
    var sha = await _changelogCommitForVersion(root, latest);
    if (sha.isEmpty) {
      final previous = _previousChangelogVersion(changelog, latest);
      if (previous != null) {
        sha = await _changelogCommitForVersion(root, previous);
      }
    }
    if (sha.isNotEmpty) {
      args
        ..clear()
        ..addAll(['log', '--pretty=format:%s', '$sha..HEAD']);
    }
  }
  final result = await Process.run('git', args, workingDirectory: root.path);
  if (result.exitCode != 0) {
    return const [];
  }
  return result.stdout
      .toString()
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
}

Future<String> _changelogCommitForVersion(Directory root, String version) async {
  final finder = await Process.run('git', [
    'log',
    '-n',
    '1',
    '--pretty=format:%H',
    '-S',
    '## [$version]',
    '--',
    'CHANGELOG.md',
  ], workingDirectory: root.path);
  if (finder.exitCode != 0) return '';
  return finder.stdout.toString().trim();
}

void _syncAppHeaderVersion(Directory root, AppVersion version) {
  final file = File('${root.path}/$appHeaderSourcePath');
  if (!file.existsSync()) {
    throw ReleaseException('Missing $appHeaderSourcePath; cannot sync the app header version.');
  }
  file.writeAsStringSync(rewriteAppHeaderVersion(file.readAsStringSync(), version));
}

String? _previousChangelogVersion(String changelog, String latest) {
  final matches = RegExp(
    r'^## \[([0-9]+\.[0-9]+\.[0-9]+(?:\+[0-9]+)?)\]',
    multiLine: true,
  ).allMatches(changelog).map((match) => match.group(1)!).toList();
  final index = matches.indexOf(latest);
  if (index == -1 || index + 1 >= matches.length) return null;
  return matches[index + 1];
}

Future<void> _runPreflight(Directory root) async {
  stdout.writeln('release: preflight secret scan');
  await _runCommand(root, 'dart', ['run', 'tool/secret_scan.dart']);
  stdout.writeln('release: preflight flutter analyze');
  await _runCommand(root, 'flutter', ['analyze']);
  stdout.writeln('release: preflight flutter test');
  await _runCommand(root, 'flutter', ['test']);
}

Future<void> _buildWeb(Directory root, Map<String, String> environment) async {
  final defines = dartDefineArgs(environment);
  stdout.writeln('release: ${describeWebBuild(defines)}');
  await _runCommand(root, 'flutter', ['build', 'web', '--release', ...defines]);
}

void _verifyVersionJson(Directory root, AppVersion version) {
  final file = File('${root.path}/build/web/version.json');
  if (!file.existsSync()) {
    throw const ReleaseException('build/web/version.json is missing after flutter build web.');
  }
  final contents = file.readAsStringSync();
  if (!versionJsonMatches(contents, version)) {
    throw ReleaseException(
      'build/web/version.json does not match pubspec.yaml ${version.pubspec}.',
    );
  }
  stdout.writeln('release: version.json matches ${version.pubspec}');
}

void _verifyLiveTarget(Directory root, ReleaseTarget target) {
  final targets = parseFirebaseHostingTargets(File('${root.path}/.firebaserc').readAsStringSync());
  assertHostingTargets(targets);
  assertFirebaseJsonTargets(File('${root.path}/firebase.json').readAsStringSync());
  final expectedSite = hostingSiteFor(target);
  final mapped = target == ReleaseTarget.prod
      ? targets[productionHostingTarget]
      : targets[previewHostingTarget];
  if (mapped == null || mapped.length != 1 || mapped.single != expectedSite) {
    throw ReleaseException('Refusing deploy: target does not map only to $expectedSite.');
  }
  if (target == ReleaseTarget.pre && mapped.contains(productionHostingSite)) {
    throw const ReleaseException('Refusing preview deploy to production site selahword.');
  }
  stdout.writeln('release: verified hosting target maps only to $expectedSite');
}

Future<void> _runCommand(Directory root, String executable, List<String> arguments) async {
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: root.path,
    mode: ProcessStartMode.inheritStdio,
  );
  final code = await process.exitCode;
  if (code != 0) {
    throw ReleaseException(
      '$executable ${redactCommandArgs(arguments).join(' ')} failed with exit code $code.',
    );
  }
}

String _isoDate(DateTime time) {
  final utc = time.toUtc();
  final month = utc.month.toString().padLeft(2, '0');
  final day = utc.day.toString().padLeft(2, '0');
  return '${utc.year}-$month-$day';
}
