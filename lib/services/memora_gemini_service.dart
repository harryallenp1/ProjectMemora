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
  // Analyze a caregiver-uploaded photograph.
  Future<MemoraAiResult> describeImage({
    required XFile image,
    required String caregiverDescription,
  }) async {
    // Caregiver information used when Gemini is unavailable.
    final savedDescription = caregiverDescription.trim();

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

    try {
      // STEP 1: Verify Firebase initialization.
      if (Firebase.apps.isEmpty) {
        debugPrint(
          'GEMINI ERROR: Firebase is not initialized.',
        );

        return useFallback();
      }

      debugPrint(
        'Firebase project: '
        '${Firebase.app().options.projectId}',
      );

      // STEP 2: Check App Check during Chrome debugging.
      // Do not print or expose the actual token.
      if (kIsWeb && kDebugMode) {
        debugPrint('Checking Firebase App Check token...');

        final appCheckToken = await FirebaseAppCheck.instance
            .getToken()
            .timeout(const Duration(seconds: 20));

        if (appCheckToken == null || appCheckToken.isEmpty) {
          debugPrint(
            'GEMINI ERROR: App Check token is missing.',
          );

          return useFallback();
        }

        debugPrint(
          'App Check token retrieved successfully.',
        );
      }

      // STEP 3: Determine image format.
      final filename = image.name.toLowerCase();

      String mimeType;

      if (filename.endsWith('.png')) {
        mimeType = 'image/png';
      } else if (filename.endsWith('.jpg') || filename.endsWith('.jpeg')) {
        mimeType = 'image/jpeg';
      } else if (filename.endsWith('.webp')) {
        mimeType = 'image/webp';
      } else {
        debugPrint(
          'GEMINI ERROR: Unsupported image format.',
        );

        return useFallback();
      }

      // STEP 4: Read the uploaded photograph.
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

      // STEP 5: Initialize Gemini using Firebase AI Logic.
      final model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-3.5-flash-lite',
      );

      debugPrint('Sending photograph to Gemini AI...');

      // Track request duration.
      final stopwatch = Stopwatch()..start();

      // STEP 6: Analyze photograph.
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

      // STEP 7: Extract Gemini description.
      final description = response.text?.trim();

      if (description == null || description.isEmpty) {
        debugPrint(
          'GEMINI ERROR: Gemini returned no description.',
        );

        return useFallback();
      }

      // Successful Gemini response.
      debugPrint(
        'GEMINI SUCCESS: Image analyzed successfully.',
      );

      return MemoraAiResult(
        description: description,
        isOfflineFallback: false,
      );
    } on TimeoutException catch (e) {
      debugPrint('GEMINI TIMEOUT: $e');

      return useFallback();
    } on FirebaseException catch (e) {
      debugPrint(
        'GEMINI FIREBASE ERROR: '
        'code=${e.code}, message=${e.message}',
      );

      return useFallback();
    } catch (e, stackTrace) {
      debugPrint(
        'GEMINI REQUEST FAILED (${e.runtimeType}): $e',
      );

      debugPrintStack(stackTrace: stackTrace);

      // Keep the application usable if Gemini fails.
      return useFallback();
    }
  }
}
