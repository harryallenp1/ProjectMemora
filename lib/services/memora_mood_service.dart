import 'dart:async';
import 'dart:math';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class MoodSupportResult {
  final String title;
  final String message;
  final String quote;
  final bool isAiGenerated;

  const MoodSupportResult({
    required this.title,
    required this.message,
    required this.quote,
    required this.isAiGenerated,
  });
}

class _MoodGuidance {
  final String title;
  final String fallback;
  final String instruction;
  final List<String> quotes;

  const _MoodGuidance({
    required this.title,
    required this.fallback,
    required this.instruction,
    required this.quotes,
  });
}

class MemoraMoodService {
  static const String modelName = String.fromEnvironment(
    'MEMORA_GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  // Mood-specific prompts and offline responses.
  static const _guidance = <String, _MoodGuidance>{
    'Happy': _MoodGuidance(
      title: 'Enjoy this happy moment',
      fallback:
          'It is lovely that you are feeling happy today. '
          'Take a moment to enjoy something that makes you smile.',
      instruction:
          "Celebrate the person's happiness warmly. "
          'Invite them to enjoy one small pleasant moment '
          'without assuming what caused their happiness.',
      quotes: [
        'Little moments of joy are worth celebrating.',
        'A smile can make an ordinary moment special.',
      ],
    ),

    'Calm': _MoodGuidance(
      title: 'Enjoy a peaceful moment',
      fallback:
          'It is nice to have a peaceful moment. '
          'You can take your time and enjoy it just as it is.',
      instruction:
          'Acknowledge their calm feeling. '
          'Encourage them to enjoy the present moment '
          'without introducing problems or pressure.',
      quotes: [
        'A quiet moment is a gift to yourself.',
        'There is no hurry. This moment is enough.',
      ],
    ),

    'Anxious': _MoodGuidance(
      title: 'One moment at a time',
      fallback:
          'Feeling worried can be difficult. '
          'You do not need to solve everything at once. '
          'Take your time, and ask your caregiver '
          'to sit with you if you need support.',
      instruction:
          'Acknowledge worry without dismissing it. '
          'Offer one gentle, optional step, such as pausing '
          'or asking a trusted caregiver to sit with them. '
          'Do not promise that everything is safe.',
      quotes: [
        'You do not have to face every moment alone.',
        'One small step at a time is enough.',
      ],
    ),

    'Sad': _MoodGuidance(
      title: 'Your feelings matter',
      fallback:
          'It is okay to feel sad. '
          'You do not need to force yourself to smile. '
          'If you would like, look at a familiar memory '
          'or spend a moment with your caregiver.',
      instruction:
          'Validate sadness kindly without telling '
          'the person to cheer up. '
          'Offer one optional comforting activity '
          'or time with a caregiver. '
          'Do not promise that sadness will disappear.',
      quotes: [
        'You deserve kindness, even on difficult days.',
        'Every feeling deserves a little compassion.',
      ],
    ),

    'Confused': _MoodGuidance(
      title: 'Let us take it slowly',
      fallback:
          'It is okay to need a little help. '
          'You can take things one step at a time. '
          'Ask your caregiver if you are unsure about something.',
      instruction:
          'Use very short, clear sentences. '
          'Acknowledge uncertainty without guessing '
          'where they are, who is present or what happened. '
          'Suggest asking a trusted caregiver for help '
          'with one thing at a time.',
      quotes: [
        'It is okay to take your time.',
        'Asking for help is a kind thing to do for yourself.',
      ],
    ),
  };

  final Random _random = Random();

  // Available immediately, even when Gemini is unavailable.
  MoodSupportResult localSupport(String mood) {
    final guidance = _guidance[mood];

    if (guidance == null) {
      throw ArgumentError.value(
        mood,
        'mood',
        'Unsupported mood',
      );
    }

    return MoodSupportResult(
      title: guidance.title,
      message: guidance.fallback,
      quote: guidance.quotes[
        _random.nextInt(guidance.quotes.length)
      ],
      isAiGenerated: false,
    );
  }

  // Generate a personalized emotional support message.
  Future<MoodSupportResult> generateSupport({
    required String mood,
    required MoodSupportResult fallback,
  }) async {
    final guidance = _guidance[mood];

    if (guidance == null) {
      return fallback;
    }

    // Verify Firebase initialization.
    if (Firebase.apps.isEmpty) {
      debugPrint(
        'MEMORA MOOD AI: Firebase is not initialized.',
      );

      return fallback;
    }

    try {
      // Compatible with firebase_ai 5.2.0.
      final model = FirebaseAI.googleAI().generativeModel(
        model: modelName,
      );

      // Build a different prompt for each selected emotion.
      final prompt = '''
You are generating a short, one-time wellbeing message for Memora,
a memory-support app designed for adults who may have memory difficulties.

Selected feeling: $mood

Mood-specific instruction:
${guidance.instruction}

Write two or three short, respectful sentences using simple English.

Validate the selected feeling.

Do not pressure the person to feel better.

Do not infantilize the person or claim to be a human or a caregiver.

Never invent facts about their life, location, family, health or memories.

Do not diagnose, give medical or medication advice, or promise improvement.

Do not claim that the person's surroundings are safe.

Never encourage the person to rely on AI instead of real people.

Only suggest gentle, optional, everyday support.

Output only the plain-text message.

Do not include a quotation, heading, list, emoji, markdown or attribution.

Maximum 400 characters.
''';

      debugPrint(
        'MEMORA MOOD AI: Generating emotional support.',
      );

      // Send the prompt to Gemini.
      final response = await model.generateContent([
        Content.text(prompt),
      ]).timeout(
        const Duration(seconds: 15),
      );

      final message = response.text?.trim();

      // Use offline support if Gemini returns an invalid response.
      if (message == null ||
          message.isEmpty ||
          message.length > 500) {
        debugPrint(
          'MEMORA MOOD AI: Missing or oversized response.',
        );

        return fallback;
      }

      debugPrint(
        'MEMORA MOOD AI: Response generated successfully.',
      );

      return MoodSupportResult(
        title: fallback.title,
        message: message,
        quote: fallback.quote,
        isAiGenerated: true,
      );

    } on TimeoutException {
      debugPrint(
        'MEMORA MOOD AI: Request timed out.',
      );

      return fallback;

    } on FirebaseException catch (error) {
      debugPrint(
        'MEMORA MOOD AI: Firebase error code=${error.code}',
      );

      return fallback;

    } catch (error) {
      debugPrint(
        'MEMORA MOOD AI: Request failed '
        '(${error.runtimeType}).',
      );

      return fallback;
    }
  }
}