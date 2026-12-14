
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:image_picker/image_picker.dart';

// Result returned by Memora AI.
class MemoraAiResult {
  final String description;
  final bool isOfflineFallback;

  const MemoraAiResult({
    required this.description,
    required this.isOfflineFallback,
  });
}

class MemoraGeminiService {
  static const String _modelName =
      'gemini-3.5-flash-lite';

  Future<MemoraAiResult> describeImage({
    required XFile image,
    required String caregiverDescription,
  }) async {
    final savedDescription =
        caregiverDescription.trim();

    final fallback = savedDescription.isNotEmpty
        ? 'AI is unavailable. Caregiver description: '
            '$savedDescription'
        : 'AI is unavailable. Please ask your caregiver '
            'to describe this photograph.';

    MemoraAiResult useFallback() {
      return MemoraAiResult(
        description: fallback,
        isOfflineFallback: true,
      );
    }

    String currentStep = 'Initialization';

    try {
      // ==========================================
      // STEP 1: VERIFY FIREBASE INITIALIZATION
      // ==========================================

      currentStep = 'Firebase initialization';

      if (Firebase.apps.isEmpty) {
        debugPrint(
          'GEMINI ERROR: Firebase is not initialized.',
        );

        return useFallback();
      }

      debugPrint('================================');
      debugPrint('MEMORA GEMINI AI STARTED');

      debugPrint(
        'Firebase project: '
        '${Firebase.app().options.projectId}',
      );

      debugPrint(
        'Firebase App ID: '
        '${Firebase.app().options.appId}',
      );

      debugPrint('Gemini model: $_modelName');

      // ==========================================
      // STEP 2: VERIFY FIREBASE APP CHECK
      // ==========================================

      currentStep = 'Firebase App Check';

      if (kIsWeb && kDebugMode) {
        debugPrint(
          'Requesting fresh Firebase App Check token...',
        );

        try {
          final appCheckToken =
              await FirebaseAppCheck.instance
                  .getToken(true)
                  .timeout(
                    const Duration(seconds: 30),
                  );

          if (appCheckToken == null ||
              appCheckToken.isEmpty) {
            debugPrint(
              'GEMINI ERROR: App Check token is missing.',
            );

            return useFallback();
          }

          // Never print the actual security token.
          debugPrint(
            'SUCCESS: App Check token retrieved.',
          );
        } on FirebaseException catch (e) {
          debugPrint(
            'APP CHECK ERROR CODE: ${e.code}',
          );

          debugPrint(
            'APP CHECK ERROR MESSAGE: ${e.message}',
          );

          if (e.message?.contains('403') ?? false) {
            debugPrint(
              'APP CHECK 403: Token request rejected.',
            );

            debugPrint(
              'Check Firebase Console > App Check > '
              'Web App > Manage debug tokens.',
            );

            debugPrint(
              'Verify that the current Chrome debug '
              'token is registered for this app.',
            );
          }

          return useFallback();
        } on TimeoutException {
          debugPrint(
            'APP CHECK TIMEOUT: Token request '
            'exceeded 30 seconds.',
          );

          return useFallback();
        }
      }

      // ==========================================
      // STEP 3: DETERMINE IMAGE FORMAT
      // ==========================================

      currentStep = 'Image format validation';

      final filename = image.name.toLowerCase();

      String mimeType;

      if (filename.endsWith('.png')) {
        mimeType = 'image/png';
      } else if (
          filename.endsWith('.jpg') ||
          filename.endsWith('.jpeg')) {
        mimeType = 'image/jpeg';
      } else if (filename.endsWith('.webp')) {
        mimeType = 'image/webp';
      } else {
        debugPrint(
          'GEMINI ERROR: Unsupported image format.',
        );

        debugPrint(
          'Supported formats: PNG, JPG, JPEG, WEBP.',
        );

        return useFallback();
      }

      debugPrint('Image MIME type: $mimeType');

      // ==========================================
      // STEP 4: READ UPLOADED PHOTOGRAPH
      // ==========================================

      currentStep = 'Reading photograph';

      final imageBytes = await image.readAsBytes();

      if (imageBytes.isEmpty) {
        debugPrint(
          'GEMINI ERROR: Uploaded image is empty.',
        );

        return useFallback();
      }

      debugPrint(
        'Image loaded: ${imageBytes.length} bytes',
      );

      // ==========================================
      // STEP 5: INITIALIZE GEMINI
      // ==========================================

      currentStep = 'Gemini model initialization';

      final model =
          FirebaseAI.googleAI().generativeModel(
        model: _modelName,
      );

      debugPrint(
        'SUCCESS: Gemini model initialized.',
      );

      // ==========================================
      // STEP 6: ANALYZE PHOTOGRAPH
      // ==========================================

      currentStep = 'Gemini image analysis';

      debugPrint(
        'Sending photograph to Gemini AI...',
      );

      final stopwatch = Stopwatch()..start();

      final response = await model.generateContent([
        Content.multi([
          TextPart(
            'You are Memora AI, a visual memory '
            'assistant for people with early-stage '
            'Alzheimer\'s disease. '
            'Describe the main visible objects in this '
            'photograph in one or two short sentences. '
            'Use simple, friendly language. '
            'Do not guess anyone\'s identity. '
            'Do not invent locations, relationships, '
            'personal memories, or other information. '
            'Only describe what is visible.',
          ),

          InlineDataPart(
            mimeType,
            imageBytes,
          ),
        ]),
      ]).timeout(
        const Duration(seconds: 90),
      );

      stopwatch.stop();

      debugPrint(
        'Gemini response time: '
        '${stopwatch.elapsed.inSeconds} seconds',
      );

      // ==========================================
      // STEP 7: EXTRACT AI DESCRIPTION
      // ==========================================

      currentStep = 'Extracting Gemini response';

      final description = response.text?.trim();

      if (description == null ||
          description.isEmpty) {
        debugPrint(
          'GEMINI ERROR: No description returned.',
        );

        return useFallback();
      }

      debugPrint(
        'GEMINI SUCCESS: Image analyzed successfully.',
      );

      return MemoraAiResult(
        description: description,
        isOfflineFallback: false,
      );

    } on TimeoutException catch (e) {
      debugPrint(
        'GEMINI TIMEOUT AT: $currentStep',
      );

      debugPrint('Timeout details: $e');

      return useFallback();

    } on FirebaseException catch (e) {
      debugPrint(
        'GEMINI FIREBASE ERROR AT: $currentStep',
      );

      debugPrint('Error code: ${e.code}');
      debugPrint('Error message: ${e.message}');

      return useFallback();

    } catch (e, stackTrace) {
      debugPrint(
        'GEMINI REQUEST FAILED AT: $currentStep',
      );

      debugPrint(
        'Error type: ${e.runtimeType}',
      );

      debugPrint('Error details: $e');

      if (kDebugMode) {
        debugPrintStack(
          stackTrace: stackTrace,
        );
      }

      return useFallback();

    } finally {
      debugPrint('MEMORA GEMINI AI FINISHED');
      debugPrint('================================');
    }
  }
}
