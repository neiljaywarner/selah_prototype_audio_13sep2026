import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release.dart';
import '../../tool/release_support.dart';

const _samplePubspec = '''
name: selah_prototype_audio_13sep2026
version: 0.5.0+54
''';

const _sampleChangelog = '''
# Changelog

Intro text.

---

## [0.5.0+54] - 2026-12-25

### Added
- Previous release.
''';

const _sampleFirebaserc = '''
{
  "projects": { "default": "selahwordapp" },
  "targets": {
    "selahwordapp": {
      "hosting": {
        "pre": ["selahword-pre"],
        "prod": ["selahword"]
      }
    }
  }
}
''';

const _sampleFirebaseJson = '''
{
  "hosting": [
    { "target": "pre", "public": "build/web" },
    { "target": "prod", "public": "build/web" }
  ]
}
''';

void main() {
  group('version parsing and bumping', () {
    test('parses pubspec version X.Y.Z+N', () {
      final version = parsePubspecVersion(_samplePubspec);
      expect(version.pubspec, '0.5.0+54');
      expect(version.name, '0.5.0');
      expect(version.build, 54);
    });

    test('bumps patch, minor, major, and build', () {
      final current = parseAppVersion('0.5.0+54');
      expect(bumpVersion(current, VersionBumpLevel.patch).pubspec, '0.5.1+55');
      expect(bumpVersion(current, VersionBumpLevel.minor).pubspec, '0.6.0+55');
      expect(bumpVersion(current, VersionBumpLevel.major).pubspec, '1.0.0+55');
      expect(bumpVersion(current, VersionBumpLevel.build).pubspec, '0.5.0+55');
    });

    test('min-build raises the build number to the requested floor', () {
      final current = parseAppVersion('0.5.0+54');
      expect(bumpVersion(current, VersionBumpLevel.patch, minBuild: 56).pubspec, '0.5.1+56');
      expect(bumpVersion(current, VersionBumpLevel.patch, minBuild: 50).pubspec, '0.5.1+55');
    });

    test('rewrites the player header version and redacts dart-define values', () {
      const source = "Text('Scripture Audio Meditation v0.5.1')";
      expect(
        rewriteAppHeaderVersion(source, parseAppVersion('0.5.2+57')),
        "Text('Scripture Audio Meditation v0.5.2')",
      );
      expect(
        redactCommandArgs(['build', 'web', '--dart-define=API_BIBLE_KEY=super-secret-value']),
        ['build', 'web', '--dart-define=API_BIBLE_KEY=<hidden>'],
      );
    });
  });

  group('changelog', () {
    test('prepends a dated Keep a Changelog section above the previous entry', () {
      final next = prependChangelog(
        _sampleChangelog,
        buildChangelogSection(
          version: parseAppVersion('0.5.1+56'),
          date: '2026-12-28',
          notes: '### Added\n- Release hygiene tooling.',
        ),
      );
      expect(next, contains('## [0.5.1+56] - 2026-12-28'));
      expect(next.indexOf('## [0.5.1+56]'), lessThan(next.indexOf('## [0.5.0+54]')));
      expect(next, contains('### Added\n- Release hygiene tooling.'));
      expect(latestChangelogVersion(next), '0.5.1+56');
    });
  });

  group('production guard', () {
    test('refuses --target prod without --confirm-prod', () {
      final options = parseReleaseArgs(['--target', 'prod']);
      expect(options.target, ReleaseTarget.prod);
      expect(options.confirmProd, isFalse);
      expect(
        () => assertProdConfirmed(options),
        throwsA(
          isA<ReleaseException>().having(
            (error) => error.message,
            'message',
            contains('--confirm-prod'),
          ),
        ),
      );
    });

    test('allows --target prod when --confirm-prod is also passed', () {
      final options = parseReleaseArgs(['--target', 'prod', '--confirm-prod']);
      expect(() => assertProdConfirmed(options), returnsNormally);
    });

    test('CLI runRelease refuses prod without confirm and writes nothing', () async {
      final temp = Directory.systemTemp.createTempSync('selah_release_prod_');
      addTearDown(() {
        if (temp.existsSync()) temp.deleteSync(recursive: true);
      });
      _writeFixtureRepo(temp);

      await expectLater(
        runRelease(
          ['--target', 'prod', '--bump-only'],
          projectRoot: temp,
          now: DateTime.utc(2026, 12, 28),
        ),
        throwsA(isA<ReleaseException>()),
      );
      expect(File('${temp.path}/pubspec.yaml').readAsStringSync(), contains('0.5.0+54'));
    });
  });

  group('dry-run', () {
    test('plans a patch bump and preview deploy without applying writes', () {
      final options = parseReleaseArgs(['--dry-run', '--target', 'pre']);
      expect(options.dryRun, isTrue);
      expect(options.target, ReleaseTarget.pre);
      final plan = planRelease(
        options: options,
        pubspecYaml: _samplePubspec,
        changelog: _sampleChangelog,
        firebasercJson: _sampleFirebaserc,
        firebaseJson: _sampleFirebaseJson,
        date: '2026-12-28',
        notes: '- Dry run notes.',
      );
      expect(plan.nextVersion.pubspec, '0.5.1+55');
      expect(plan.hostingSite, previewHostingSite);
      expect(plan.commands, contains('firebase deploy --only hosting:pre --project selahwordapp'));
      expect(plan.commands, contains('update $appHeaderSourcePath header to 0.5.1'));
      expect(
        plan.commands,
        isNot(contains('firebase deploy --only hosting:prod --project selahwordapp')),
      );

      final report = formatDryRun(plan, pubspecYaml: _samplePubspec, changelog: _sampleChangelog);
      expect(report, contains('dry-run: no files will be written and nothing will be deployed'));
      expect(report, contains('next version:    0.5.1+55'));
      expect(report, contains('+version: 0.5.1+55'));
      expect(report, contains('+## [0.5.1+55] - 2026-12-28'));
    });

    test('CLI bump-only updates pubspec, changelog, and the player header', () async {
      final temp = Directory.systemTemp.createTempSync('selah_release_bump_');
      addTearDown(() {
        if (temp.existsSync()) temp.deleteSync(recursive: true);
      });
      _writeFixtureRepo(temp);

      final code = await runRelease(
        ['--bump-only', '--bump', 'patch', '--note', 'Bump notes'],
        projectRoot: temp,
        now: DateTime.utc(2026, 12, 28),
      );

      expect(code, 0);
      expect(File('${temp.path}/pubspec.yaml').readAsStringSync(), contains('0.5.1+55'));
      expect(File('${temp.path}/CHANGELOG.md').readAsStringSync(), contains('## [0.5.1+55]'));
      expect(
        File('${temp.path}/$appHeaderSourcePath').readAsStringSync(),
        contains('Scripture Audio Meditation v0.5.1'),
      );
    });

    test('CLI dry-run leaves fixture files unchanged', () async {
      final temp = Directory.systemTemp.createTempSync('selah_release_dry_');
      addTearDown(() {
        if (temp.existsSync()) temp.deleteSync(recursive: true);
      });
      _writeFixtureRepo(temp);
      final beforePubspec = File('${temp.path}/pubspec.yaml').readAsStringSync();
      final beforeChangelog = File('${temp.path}/CHANGELOG.md').readAsStringSync();

      final code = await runRelease(
        ['--dry-run', '--bump', 'patch', '--target', 'pre', '--note', 'Preview notes'],
        projectRoot: temp,
        now: DateTime.utc(2026, 12, 28),
      );

      expect(code, 0);
      expect(File('${temp.path}/pubspec.yaml').readAsStringSync(), beforePubspec);
      expect(File('${temp.path}/CHANGELOG.md').readAsStringSync(), beforeChangelog);
      expect(
        File('${temp.path}/$appHeaderSourcePath').readAsStringSync(),
        contains('Scripture Audio Meditation v0.5.0'),
      );
    });
  });

  group('hosting targets', () {
    test('preview mapping cannot include production site selahword', () {
      expect(
        () => assertHostingTargets({
          'pre': ['selahword'],
          'prod': ['selahword'],
        }),
        throwsA(isA<ReleaseException>()),
      );
    });

    test('repo firebase config maps pre and prod to distinct sites', () {
      final firebaserc = File('.firebaserc').readAsStringSync();
      final firebaseJson = File('firebase.json').readAsStringSync();
      final targets = parseFirebaseHostingTargets(firebaserc);
      assertHostingTargets(targets);
      assertFirebaseJsonTargets(firebaseJson);
      expect(targets['pre'], ['selahword-pre']);
      expect(targets['prod'], ['selahword']);
      expect(firebaseDeployArgs(ReleaseTarget.pre), contains('hosting:pre'));
      expect(firebaseDeployArgs(ReleaseTarget.prod), contains('hosting:prod'));
    });
  });
}

void _writeFixtureRepo(Directory root) {
  File('${root.path}/pubspec.yaml').writeAsStringSync(_samplePubspec);
  File('${root.path}/CHANGELOG.md').writeAsStringSync(_sampleChangelog);
  File('${root.path}/.firebaserc').writeAsStringSync(_sampleFirebaserc);
  File('${root.path}/firebase.json').writeAsStringSync(_sampleFirebaseJson);
  final header = File('${root.path}/$appHeaderSourcePath');
  header.parent.createSync(recursive: true);
  header.writeAsStringSync("const subtitle = 'Scripture Audio Meditation v0.5.0';\n");
}
