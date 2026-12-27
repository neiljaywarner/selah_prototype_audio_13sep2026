import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/cache/public_domain_passage_text.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/'
    'chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/audio_mode.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/passage_share.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _OnlineJohn16Adapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (!options.uri.path.contains('/JHN/16')) {
      return ResponseBody.fromString(
        '{}',
        404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'chapter': {
          'content': [
            {
              'type': 'verse',
              'number': 32,
              'content': [
                'Look, an hour is coming and has already come when you will be scattered.',
              ],
            },
            {
              'type': 'verse',
              'number': 33,
              'content': ['I have told you these things so that in Me you may have peace.'],
            },
          ],
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async => 1,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.ryanheise.just_audio.methods'),
      (call) async {
        if (call.method == 'init') {
          final id = (call.arguments as Map?)?['id'] as String? ?? 'test-player';
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(MethodChannel('com.ryanheise.just_audio.methods.$id'), (
                playerCall,
              ) async {
                if (playerCall.method == 'load') {
                  return {'duration': 10000000};
                }
                return {};
              });
          return {'id': id};
        }
        return {};
      },
    );
  });

  Future<ProviderContainer> makeContainer({
    required String translation,
    HttpClientAdapter? publicDomainAdapter,
  }) async {
    SharedPreferences.setMockInitialValues({
      UserPreferences.lastTranslationKey: translation,
      UserPreferences.experimentalApiBibleNarratorKey: true,
    });
    final prefs = await SharedPreferences.getInstance();
    final overrides = [sharedPreferencesProvider.overrideWithValue(prefs)];
    if (publicDomainAdapter != null) {
      overrides.add(
        publicDomainPassageTextProvider.overrideWithValue(
          PublicDomainPassageText(dio: Dio()..httpClientAdapter = publicDomainAdapter),
        ),
      );
    }
    final container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);
    return container;
  }

  Future<void> playShared(ProviderContainer container, String reference) async {
    final notifier = container.read(chapterPlayerProvider.notifier);
    final passage = PassageShareLink.tryParse(reference);
    expect(passage, isNotNull);
    notifier.presentSharedPassage(passage!);
    await notifier.play();
    if (container.read(chapterPlayerProvider).readAloudPrompt) {
      await notifier.confirmReadAloud();
    }
  }

  test('online TTS fallback keeps isOffline false after a live scripture fetch', () async {
    final container = await makeContainer(
      translation: 'BSB',
      publicDomainAdapter: _OnlineJohn16Adapter(),
    );

    await playShared(container, 'John 16:32-33');

    final state = container.read(chapterPlayerProvider);
    expect(state.currentChapter.textContent, contains('Look, an hour is coming'));
    expect(state.audioMode, AudioMode.tts);
    expect(state.isOffline, isFalse);
  });

  test('genuine offline cache loading still sets isOffline true', () async {
    final container = await makeContainer(translation: 'BSB');

    await playShared(container, 'Psalm 62:5-7');

    final state = container.read(chapterPlayerProvider);
    expect(state.currentChapter.textContent, contains('Rest in God alone'));
    expect(state.isOffline, isTrue);
  });
}
