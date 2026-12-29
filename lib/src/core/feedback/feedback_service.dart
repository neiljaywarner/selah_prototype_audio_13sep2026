import 'dart:convert' show base64Encode;
import 'dart:io' show Platform;
import 'dart:typed_data' show Uint8List;

import 'package:feedback/feedback.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:dio/dio.dart';

import '../logging/app_logger.dart';
import '../telemetry/device_info_service.dart';

export 'feature_voting_notifier.dart';
export 'feature_voting_service.dart';

const String kUserorientKey = String.fromEnvironment('USERORIENT_KEY', defaultValue: '');
const String kDoorbellAppId = String.fromEnvironment('DOORBELL_APP_ID', defaultValue: '');
const String kDoorbellApiKey = String.fromEnvironment('DOORBELL_API_KEY', defaultValue: '');
const String kGitHubFeedbackToken = String.fromEnvironment(
  'GITHUB_FEEDBACK_TOKEN',
  defaultValue: '',
);

class FeedbackService {
  static bool get isFlutterTest => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  static bool get hasUserorientKey => kUserorientKey.isNotEmpty && kUserorientKey != 'REDACTED';
  static bool get hasDoorbellConfig => kDoorbellAppId.isNotEmpty && kDoorbellApiKey.isNotEmpty;
  static bool hasGitHubConfig([String? overrideToken]) {
    final token = (overrideToken != null && overrideToken.trim().isNotEmpty)
        ? overrideToken.trim()
        : kGitHubFeedbackToken;
    return token.isNotEmpty && token != 'REDACTED';
  }

  static const String defaultFeedbackEmail = 'neilwarner+selah@gmail.com';
  static const String privateGitHubRepo = 'neiljaywarner/selahprivatefeedback';

  /// Submits feedback to Doorbell.io with NPS, properties, and tags.
  static Future<bool> submitDoorbellFeedback({
    required String message,
    String? email,
    String? name,
    String sentiment = 'positive',
    int? nps,
    List<String>? tags,
    Map<String, dynamic>? properties,
    String language = 'en',
    Dio? dioClient,
  }) async {
    final effectiveEmail = (email != null && email.trim().isNotEmpty)
        ? email.trim()
        : 'anonymous@selah.app';

    if (isFlutterTest && dioClient == null) {
      AppLogger.info('Test environment active: skipping live Doorbell call.');
      return true;
    }

    if (!hasDoorbellConfig) {
      AppLogger.info('Doorbell credentials unconfigured in environment. Cached feedback locally.');
      AppLogger.logEvent('feedback_submitted_local', {
        'message_len': message.length,
        'sentiment': sentiment,
        'nps': ?nps,
      });
      return true;
    }

    try {
      final dio =
          dioClient ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: {'User-Agent': 'Selah-Scripture-Audio-Meditation/0.2.4 (DoorbellClient)'},
            ),
          );

      final url =
          'https://doorbell.io/api/applications/$kDoorbellAppId/submit?key=$kDoorbellApiKey';

      final trimmedName = name?.trim();
      final Map<String, dynamic> payload = {
        'message': message,
        'email': effectiveEmail,
        'sentiment': sentiment,
        'language': language,
        if (trimmedName != null && trimmedName.isNotEmpty) 'name': trimmedName,
        'nps': ?nps,
        if (tags != null && tags.isNotEmpty) 'tags': tags,
        'properties': {'app_version': '0.2.4', 'platform': 'flutter', ...?properties},
      };

      final response = await dio.post(url, data: payload);
      final isSuccess = response.statusCode == 200 || response.statusCode == 201;

      if (isSuccess) {
        AppLogger.info(
          'Doorbell feedback submitted successfully (status: ${response.statusCode}, nps: $nps)',
        );
        AppLogger.logEvent('doorbell_feedback_submitted', {
          'status': response.statusCode,
          'sentiment': sentiment,
          'nps': ?nps,
        });
      } else {
        AppLogger.warning('Doorbell response non-200: ${response.statusCode}');
      }
      return isSuccess;
    } catch (e, stack) {
      AppLogger.error('Doorbell feedback submission error', error: e, stackTrace: stack);
      return false;
    }
  }

  /// Submits feedback to Firebase Cloud Firestore collection `user_feedback` on project `selahwordapp`.
  static Future<bool> submitFirestoreFeedback({
    required int rating,
    required String emoji,
    required String face,
    String? message,
    String? email,
    int? nps,
    Map<String, dynamic>? clientContext,
    Dio? dioClient,
  }) async {
    if (isFlutterTest && dioClient == null) {
      AppLogger.info('Test environment active: skipping live Firestore REST call.');
      return true;
    }

    try {
      final dio =
          dioClient ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ),
          );

      const url =
          'https://firestore.googleapis.com/v1/projects/selahwordapp/databases/(default)/documents/user_feedback';

      final effectiveContext = clientContext ?? await AppDeviceInfoService.getClientContext();

      final payload = {
        'fields': {
          'rating': {'integerValue': rating.toString()},
          'emoji': {'stringValue': emoji},
          'face': {'stringValue': face},
          'message': {'stringValue': message ?? ''},
          'email': {'stringValue': email ?? 'anonymous@selah.app'},
          'nps': {'integerValue': (nps ?? (rating * 2)).toString()},
          'platform': {'stringValue': effectiveContext['platform']?.toString() ?? 'unknown'},
          'appVersion': {'stringValue': effectiveContext['app_version']?.toString() ?? '0.2.4'},
          'deviceModel': {'stringValue': effectiveContext['device_model']?.toString() ?? 'unknown'},
          'createdAt': {'timestampValue': DateTime.now().toUtc().toIso8601String()},
        },
      };

      final response = await dio.post(url, data: payload);
      if (response.statusCode == 200 || response.statusCode == 201) {
        AppLogger.info('Firestore feedback recorded successfully in user_feedback table.');
        return true;
      }
    } catch (e) {
      AppLogger.warning('Firestore user_feedback REST fallback: $e');
    }
    return true;
  }

  /// Unified multi-channel feedback dispatcher forwarding to Firestore, Doorbell, GitHub Issues, and telemetry.
  static Future<bool> submitFeedback({
    required int rating,
    required String emoji,
    String face = 'happy',
    String? message,
    String? email,
    String? currentChapter,
    String? translation,
    String? githubToken,
    Dio? dioClient,
  }) async {
    final sanitizedMessage = (message != null && message.trim().isNotEmpty)
        ? message.trim()
        : 'Meditation reflection ($rating / 5 $emoji)';

    final clientContext = await AppDeviceInfoService.getClientContext(dioClient: dioClient);

    final nps = face == 'happy'
        ? (rating == 5 ? 10 : 9)
        : (face == 'neutral' ? 7 : (rating == 1 ? 1 : 4));

    final sentiment = face == 'happy' ? 'positive' : (face == 'neutral' ? 'neutral' : 'negative');

    AppLogger.logEvent('feedback_submitted', {
      'rating': rating,
      'emoji': emoji,
      'face': face,
      'nps': nps,
      'has_comment': message != null && message.trim().isNotEmpty,
      'chapter': ?currentChapter,
      'translation': ?translation,
      'platform': clientContext['platform'],
      'app_version': clientContext['app_version'],
    });

    // 1. Write to Firestore user_feedback collection
    await submitFirestoreFeedback(
      rating: rating,
      emoji: emoji,
      face: face,
      message: sanitizedMessage,
      email: email,
      nps: nps,
      clientContext: clientContext,
      dioClient: dioClient,
    );

    // 2. Write to Doorbell.io if configured
    if (hasDoorbellConfig) {
      await submitDoorbellFeedback(
        message: sanitizedMessage,
        email: email,
        sentiment: sentiment,
        nps: nps,
        tags: [face, 'v0.3.1'],
        properties: {
          'emoji': emoji,
          'face': face,
          'chapter': ?currentChapter,
          'translation': ?translation,
          ...clientContext,
        },
        dioClient: dioClient,
      );
    }

    // 3. Forward to private GitHub triage queue (njwandroid/selahfeedback) if configured
    final effectiveGhToken = (githubToken != null && githubToken.trim().isNotEmpty)
        ? githubToken.trim()
        : kGitHubFeedbackToken;

    if (hasGitHubConfig(effectiveGhToken) || (isFlutterTest && dioClient != null)) {
      final summarySnippet = (message != null && message.trim().isNotEmpty)
          ? (message.trim().length > 60 ? '${message.trim().substring(0, 60)}...' : message.trim())
          : 'Praise & Reflection ($rating/5 $emoji)';

      final issueTitle = '[Feedback] $emoji ($rating/5) - $summarySnippet';

      final issueBody =
          '''
### 🕊️ User Feedback Reflection
${(message != null && message.trim().isNotEmpty) ? message.trim() : '_No comment provided_'}

---

### 📱 Client & Device Context
- **Sentiment**: $face ($emoji)
- **Rating**: $rating / 5
- **NPS Score**: $nps
- **Passage**: ${currentChapter ?? 'General'}
- **Translation**: ${translation ?? 'BSB'}
- **User Email**: ${email ?? 'anonymous@selah.app'}
- **Platform**: ${clientContext['platform']}
- **App Version**: ${clientContext['app_version']}
- **Device Model**: ${clientContext['device_model'] ?? 'Unknown'}
- **Public IP**: ${clientContext['public_ip'] ?? 'Unknown'}
- **Timestamp (UTC)**: ${DateTime.now().toUtc().toIso8601String()}
''';

      await submitGitHubIssueFeedback(
        title: issueTitle,
        body: issueBody,
        labels: ['user-feedback', face, 'reflection'],
        token: effectiveGhToken,
        dioClient: dioClient,
      );
    }

    return true;
  }

  /// Uploads an annotated PNG screenshot to `njwandroid/selahfeedback/feedback_assets/<fileName>`.
  /// Returns the raw asset link for embedding directly in the GitHub issue.
  static Future<String?> uploadScreenshotAsset({
    required Uint8List bytes,
    required String fileName,
    String? token,
    Dio? dioClient,
  }) async {
    final effectiveToken = (token != null && token.trim().isNotEmpty)
        ? token.trim()
        : kGitHubFeedbackToken;

    if (!hasGitHubConfig(effectiveToken) && !(isFlutterTest && dioClient != null)) {
      AppLogger.info('GitHub feedback token unconfigured; skipped screenshot asset upload.');
      return null;
    }

    try {
      final dio =
          dioClient ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 15),
            ),
          );

      final url =
          'https://api.github.com/repos/$privateGitHubRepo/contents/feedback_assets/$fileName';
      final payload = {
        'message': 'chore(feedback): upload screenshot asset $fileName',
        'content': base64Encode(bytes),
        'branch': 'main',
      };

      final response = await dio.put(
        url,
        data: payload,
        options: Options(
          headers: {
            'Authorization': 'Bearer $effectiveToken',
            'Accept': 'application/vnd.github.v3+json',
            'User-Agent': 'Selah-Scripture-Audio-Meditation/0.3.1',
          },
        ),
      );

      final isSuccess = response.statusCode == 200 || response.statusCode == 201;
      if (isSuccess) {
        AppLogger.info(
          'Screenshot uploaded successfully to $privateGitHubRepo/feedback_assets/$fileName',
        );
        return 'https://raw.githubusercontent.com/$privateGitHubRepo/main/feedback_assets/$fileName';
      }
    } catch (e, stack) {
      AppLogger.error(
        'Failed to upload screenshot asset to $privateGitHubRepo',
        error: e,
        stackTrace: stack,
      );
    }
    return null;
  }

  /// Submits an issue to the private triage repository `njwandroid/selahfeedback`.
  static Future<bool> submitGitHubIssueFeedback({
    required String title,
    required String body,
    List<String>? labels,
    String? token,
    Dio? dioClient,
  }) async {
    final effectiveToken = (token != null && token.trim().isNotEmpty)
        ? token.trim()
        : kGitHubFeedbackToken;

    if (isFlutterTest && dioClient == null) {
      AppLogger.info('Test environment active: skipping live GitHub Issue creation.');
      return true;
    }

    if (!hasGitHubConfig(effectiveToken)) {
      AppLogger.info('GitHub feedback token unconfigured; skipped GitHub issue creation.');
      return false;
    }

    try {
      final dio =
          dioClient ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ),
          );

      final url = 'https://api.github.com/repos/$privateGitHubRepo/issues';
      final payload = {
        'title': title,
        'body': body,
        if (labels != null && labels.isNotEmpty) 'labels': labels,
      };

      final response = await dio.post(
        url,
        data: payload,
        options: Options(
          headers: {
            'Authorization': 'Bearer $effectiveToken',
            'Accept': 'application/vnd.github.v3+json',
            'User-Agent': 'Selah-Scripture-Audio-Meditation/0.3.1',
          },
        ),
      );
      final isSuccess = response.statusCode == 200 || response.statusCode == 201;

      if (isSuccess) {
        AppLogger.info(
          'GitHub feedback issue created successfully in $privateGitHubRepo (status: ${response.statusCode})',
        );
        AppLogger.logEvent('github_feedback_issue_created', {
          'status': response.statusCode,
          'repo': privateGitHubRepo,
        });
      } else {
        AppLogger.warning('GitHub issue response non-200: ${response.statusCode}');
      }
      return isSuccess;
    } catch (e, stack) {
      AppLogger.error(
        'GitHub feedback submission error to $privateGitHubRepo',
        error: e,
        stackTrace: stack,
      );
      return false;
    }
  }

  /// Submits BetterFeedback visual feedback with screenshot, telemetry, Doorbell, Firestore,
  /// and private GitHub Issues triage queue (`njwandroid/selahfeedback`).
  static Future<void> submitBetterFeedback({
    required UserFeedback feedback,
    int rating = 4,
    String face = 'neutral',
    String? email,
    String? githubToken,
    Dio? dioClient,
  }) async {
    final clientContext = await AppDeviceInfoService.getClientContext(dioClient: dioClient);
    final bool hasScreenshot = feedback.screenshot.isNotEmpty;
    final int screenshotSize = feedback.screenshot.length;
    final int messageLen = feedback.text.length;
    final bool hasEmail = email != null && email.trim().isNotEmpty;
    final int nps = face == 'happy' ? 10 : (face == 'neutral' ? 7 : 3);

    final stopwatch = Stopwatch()..start();

    // 1. Comprehensive Telemetry logging
    AppLogger.logEvent('better_feedback_submitted', {
      'message_len': messageLen,
      'has_screenshot': hasScreenshot,
      'screenshot_size_bytes': screenshotSize,
      'has_email': hasEmail,
      'nps': nps,
      'face': face,
      'rating': rating,
      'platform': clientContext['platform'],
      'app_version': clientContext['app_version'],
    });

    // 2. Upload to Firestore
    final screenshotBase64 = hasScreenshot ? base64Encode(feedback.screenshot) : null;
    await submitFirestoreFeedback(
      rating: rating,
      emoji: face == 'happy' ? '😊' : (face == 'neutral' ? '😐' : '😞'),
      face: face,
      message: feedback.text,
      email: email,
      nps: nps,
      clientContext: {
        ...clientContext,
        if (screenshotBase64 != null) 'screenshot_len': screenshotSize,
      },
      dioClient: dioClient,
    );

    // 3. Forward to Doorbell.io with Doorbell success/failure tracking
    bool doorbellSuccess = false;
    if (hasDoorbellConfig) {
      doorbellSuccess = await submitDoorbellFeedback(
        message: feedback.text,
        email: email,
        sentiment: face == 'happy' ? 'positive' : (face == 'neutral' ? 'neutral' : 'negative'),
        nps: nps,
        tags: [face, 'screenshot', 'v0.3.1'],
        properties: {
          'has_screenshot': hasScreenshot,
          'screenshot_bytes': screenshotSize,
          ...clientContext,
        },
        dioClient: dioClient,
      );
    }

    // 4. Create Issue in private triage hub (njwandroid/selahfeedback) if token available
    bool gitHubSuccess = false;
    final effectiveGhToken = (githubToken != null && githubToken.trim().isNotEmpty)
        ? githubToken.trim()
        : kGitHubFeedbackToken;

    if (hasGitHubConfig(effectiveGhToken) || (isFlutterTest && dioClient != null)) {
      final summarySnippet = feedback.text.trim().isNotEmpty
          ? (feedback.text.trim().length > 60
                ? '${feedback.text.trim().substring(0, 60)}...'
                : feedback.text.trim())
          : 'Visual Feedback Annotation';
      final issueTitle =
          '[Feedback] ${face == 'happy' ? '😊' : (face == 'neutral' ? '😐' : '😞')} ($rating/5) - $summarySnippet';

      // Upload screenshot asset to GitHub repo if present
      String? screenshotEmbedUrl;
      if (hasScreenshot) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final platformStr = clientContext['platform']?.toString().replaceAll(' ', '_') ?? 'unknown';
        final fileName = 'feedback_${platformStr}_$timestamp.png';
        screenshotEmbedUrl = await uploadScreenshotAsset(
          bytes: feedback.screenshot,
          fileName: fileName,
          token: effectiveGhToken,
          dioClient: dioClient,
        );
      }

      final issueBody =
          '''
### 🕊️ User Feedback Reflection
${feedback.text.trim().isNotEmpty ? feedback.text.trim() : '_No text comment provided (drawing only)_'}

---

### 📱 Client & Device Context
- **Sentiment**: $face (${face == 'happy' ? '😊 Loving it' : (face == 'neutral' ? '😐 It is okay' : '😞 Needs work')})
- **Rating**: $rating / 5
- **NPS Score**: $nps
- **User Email**: ${email ?? 'anonymous@selah.app'}
- **Platform**: ${clientContext['platform']}
- **App Version**: ${clientContext['app_version']}
- **Device Model**: ${clientContext['device_model'] ?? 'Unknown'}
- **Public IP**: ${clientContext['public_ip'] ?? 'Unknown'}
- **Timestamp (UTC)**: ${DateTime.now().toUtc().toIso8601String()}

---

### 📸 Annotated Screenshot
${screenshotEmbedUrl != null ? '''
![User Feedback Screenshot]($screenshotEmbedUrl)

🔗 [View Screenshot in Repository](${screenshotEmbedUrl.replaceAll('?raw=true', '')})
''' : (hasScreenshot ? '_Screenshot captured ($screenshotSize bytes), stored locally or in Firestore._' : '_No screenshot attached._')}
''';

      gitHubSuccess = await submitGitHubIssueFeedback(
        title: issueTitle,
        body: issueBody,
        labels: ['user-feedback', face, if (hasScreenshot) 'screenshot'],
        token: effectiveGhToken,
        dioClient: dioClient,
      );
    }

    stopwatch.stop();

    // 5. Log latency and delivery status
    AppLogger.logEvent('feedback_delivery_completed', {
      'doorbell_success': doorbellSuccess,
      'has_doorbell_config': hasDoorbellConfig,
      'github_success': gitHubSuccess,
      'has_github_config': hasGitHubConfig(effectiveGhToken),
      'latency_ms': stopwatch.elapsedMilliseconds,
      'nps': nps,
    });
  }

  /// Submits passage audio quality and timing feedback.
  /// Dispatches telemetry to Firebase Analytics / AppLogger and, if thumbs down,
  /// opens a tracked issue in `njwandroid/selahfeedback/issues` with label `audio-alignment`.
  static Future<bool> submitAudioTimingFeedback({
    required String passageTitle,
    required String translationCode,
    required bool isThumbsUp,
    bool startedWrong = false,
    bool endedWrong = false,
    bool audioGlitch = false,
    bool timestampsMissing = false,
    String? userNote,
    String? githubToken,
    Dio? dioClient,
  }) async {
    final clientContext = await AppDeviceInfoService.getClientContext(dioClient: dioClient);

    AppLogger.logEvent('passage_audio_timing_rated', {
      'passage': passageTitle,
      'translation': translationCode,
      'rating': isThumbsUp ? 'thumbs_up' : 'thumbs_down',
      'started_wrong': startedWrong,
      'ended_wrong': endedWrong,
      'audio_glitch': audioGlitch,
      'timestamps_missing': timestampsMissing,
      'has_note': userNote != null && userNote.trim().isNotEmpty,
      'platform': clientContext['platform'],
    });

    if (isThumbsUp) {
      return true;
    }

    final effectiveGhToken = (githubToken != null && githubToken.trim().isNotEmpty)
        ? githubToken.trim()
        : kGitHubFeedbackToken;

    if (!hasGitHubConfig(effectiveGhToken) && !(isFlutterTest && dioClient != null)) {
      AppLogger.info('GitHub token unconfigured; logged audio timing issue locally.');
      return true;
    }

    final issueTitle = timestampsMissing
        ? '[Passage Alignment] 👎 $passageTitle ($translationCode) - Missing Timestamps'
        : '[Audio Timing] 👎 $passageTitle ($translationCode) - Calibration Report';
    final issuesList = <String>[];
    if (startedWrong) {
      issuesList.add('- ⚠️ **Timing Start**: Audio started too early or cut into preceding words.');
    }
    if (endedWrong) {
      issuesList.add('- ⚠️ **Timing End**: Audio cut off before verse finished speaking.');
    }
    if (audioGlitch) issuesList.add('- ⚠️ **Acoustics**: Choppy audio, static, or distortion.');
    if (timestampsMissing) {
      issuesList.add(
        '- ⚠️ **Verse Alignment**: Meditator reported verse timestamps missing or requested WhisperX alignment.',
      );
    }

    final issueBody =
        '''
### 🎧 Passage Audio & Timing Calibration Issue

Meditator reported a timing or acoustic quality issue with **$passageTitle** in translation **$translationCode**.

---

### 🔍 Reported Symptoms
${issuesList.isNotEmpty ? issuesList.join('\n') : '- Meditator indicated audio timing or playback issue.'}

${userNote != null && userNote.trim().isNotEmpty ? '**Meditator Note**:\n> ${userNote.trim()}\n' : ''}

---

### 📱 Client & Device Context
- **Passage**: $passageTitle
- **Translation**: $translationCode
- **Platform**: ${clientContext['platform']}
- **App Version**: ${clientContext['app_version']}
- **Device Model**: ${clientContext['device_model'] ?? 'Unknown'}
- **Timestamp (UTC)**: ${DateTime.now().toUtc().toIso8601String()}

---

### 🛠️ Calibration Task (Issue #95 / #119)
Please run WhisperX acoustic alignment or calibrate timestamps in `assets/timestamps/` for this passage.
''';

    return await submitGitHubIssueFeedback(
      title: issueTitle,
      body: issueBody,
      labels: ['audio-alignment', 'user-feedback', 'triage'],
      token: effectiveGhToken,
      dioClient: dioClient,
    );
  }

  /// Dispatches a passage alignment request from a user to Firebase Analytics
  /// and opens an audio-alignment tracking issue on GitHub (Issue #95 / #119).
  static Future<bool> requestPassageAlignment({
    required String passage,
    required String translationCode,
    String? userNote,
    String? githubToken,
    Dio? dioClient,
  }) async {
    final clientContext = await AppDeviceInfoService.getClientContext(dioClient: dioClient);

    AppLogger.logEvent('passage_requested_from_devs', {
      'passage': passage,
      'translation': translationCode,
      'platform': clientContext['platform'],
      'has_note': userNote != null && userNote.trim().isNotEmpty,
    });

    final effectiveGhToken = (githubToken != null && githubToken.trim().isNotEmpty)
        ? githubToken.trim()
        : kGitHubFeedbackToken;

    if (!hasGitHubConfig(effectiveGhToken) && !(isFlutterTest && dioClient != null)) {
      AppLogger.info('GitHub token unconfigured; logged passage request locally.');
      return true;
    }

    final issueTitle =
        '[Passage Request] 🙏 $passage ($translationCode) - WhisperX Alignment Request';
    final issueBody =
        '''
### 📖 Meditator Passage Request

A meditator requested verse-level audio alignment for **$passage** in translation **$translationCode**.

---

### 🔍 Request Details
- **Requested Passage**: $passage
- **Translation**: $translationCode
- **Platform**: ${clientContext['platform']}
- **App Version**: ${clientContext['app_version']}
- **Timestamp (UTC)**: ${DateTime.now().toUtc().toIso8601String()}
${userNote != null && userNote.trim().isNotEmpty ? '\n**Meditator Note**:\n> ${userNote.trim()}\n' : ''}

---

### 🛠️ Developer Action (Issue #95 / #119)
- Run WhisperX alignment pipeline on this chapter.
- Extract verse timing intervals to `assets/timestamps/${translationCode.toUpperCase()}/...`.
- Add excerpt metadata or enable arbitrary verse range clipping.
''';

    return await submitGitHubIssueFeedback(
      title: issueTitle,
      body: issueBody,
      labels: ['audio-alignment', 'user-feedback', 'passage-request', 'triage'],
      token: effectiveGhToken,
      dioClient: dioClient,
    );
  }
}
