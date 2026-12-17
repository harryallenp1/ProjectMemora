import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

import '../models/user.dart';
import '../screens/add_item_screen.dart';
import '../services/database_service.dart';
import '../theme/memora_theme.dart';

class VoiceCommandWidget extends StatefulWidget {
  final User user;
  final VoidCallback? onVoiceSaved;
  final Future<void> Function()? onItemAdded;

  const VoiceCommandWidget({
    super.key,
    required this.user,
    this.onVoiceSaved,
    this.onItemAdded,
  });

  @override
  State<VoiceCommandWidget> createState() =>
      _VoiceCommandWidgetState();
}

class _VoiceCommandWidgetState
    extends State<VoiceCommandWidget> {
  static final stt.SpeechToText _speech =
      stt.SpeechToText();

  static _VoiceCommandWidgetState? _owner;
  static Future<bool>? _initializing;

  final FlutterTts _tts = FlutterTts();
  final DatabaseService _db = DatabaseService();

  bool _starting = false;
  bool _sessionActive = false;
  bool _isListening = false;
  bool _finishing = false;
  bool _saving = false;

  String _command = '';
  String _finalWords = '';

  String _status =
      'Tap the microphone and say a short phrase.';

  Timer? _finishTimer;
  int _session = 0;

  bool get _busy =>
      _starting || _finishing || _saving;

  Future<bool> _ensureInitialized() async {
    final future =
        _initializing ??= _speech.initialize(
      onStatus: (status) =>
          _owner?._handleStatus(status),
      onError: (error) =>
          _owner?._handleError(error.errorMsg),
    );

    try {
      final available = await future;

      if (!available &&
          identical(_initializing, future)) {
        _initializing = null;
      }

      return available;
    } catch (_) {
      if (identical(_initializing, future)) {
        _initializing = null;
      }

      rethrow;
    }
  }

  void _handleStatus(String status) {
    if (!mounted || !_sessionActive) return;

    if (status == 'listening') {
      setState(() {
        _isListening = true;
        _finishing = false;
        _status =
            'Listening... Tap stop when you finish.';
      });
    } else if (status == 'notListening') {
      _waitForFinalResult();
    } else if (status == 'done') {
      unawaited(_finishSession());
    }
  }

  void _handleError(String message) {
    if (!mounted || !_sessionActive) return;

    if (_finalWords.isNotEmpty) {
      unawaited(_finishSession());
      return;
    }

    _finishTimer?.cancel();
    _sessionActive = false;
    _session++;

    if (identical(_owner, this)) {
      _owner = null;
    }

    setState(() {
      _isListening = false;
      _finishing = false;
      _starting = false;
      _status =
          'Speech could not be recognized. Please try again.';
    });

    debugPrint('Voice recognition error: $message');
  }

  void _waitForFinalResult() {
    if (!mounted || !_sessionActive) return;

    setState(() {
      _isListening = false;
      _finishing = true;
      _status = 'Finishing recognition...';
    });

    _finishTimer?.cancel();

    _finishTimer = Timer(
      const Duration(seconds: 4),
      () {
        unawaited(_finishSession());
      },
    );
  }

  Future<void> _listen() async {
    if (_busy) return;

    if (_sessionActive) {
      _waitForFinalResult();

      try {
        await _speech.stop();
      } catch (_) {
        if (mounted) {
          _handleError('Unable to stop recognition.');
        }
      }

      return;
    }

    final userId = widget.user.id;

    if (userId == null) {
      setState(() {
        _status =
            'Please sign in again to save voice records.';
      });

      return;
    }

    if (_owner != null &&
        !identical(_owner, this)) {
      setState(() {
        _status =
            'Another voice session is finishing. Try again.';
      });

      return;
    }

    _owner = this;

    setState(() {
      _starting = true;
      _status = 'Checking microphone access...';
      _command = '';
      _finalWords = '';
    });

    try {
      await _tts.stop();

      if (!mounted) return;

      final available =
          await _ensureInitialized();

      if (!mounted ||
          !identical(_owner, this)) {
        return;
      }

      if (!available) {
        _owner = null;

        setState(() {
          _starting = false;
          _status =
              'Microphone or speech recognition is unavailable.';
        });

        return;
      }

      final currentSession = ++_session;

      _sessionActive = true;

      setState(() {
        _starting = false;
        _isListening = true;
        _status =
            'Listening... Tap stop when you finish.';
      });

      await _speech.listen(
        onResult: (result) {
          if (!mounted ||
              !_sessionActive ||
              currentSession != _session ||
              !identical(_owner, this)) {
            return;
          }

          final recognized =
              result.recognizedWords.trim();

          if (recognized.isEmpty) return;

          setState(() {
            _command = recognized;
          });

          if (result.finalResult) {
            _finalWords = recognized;

            unawaited(_finishSession());
          }
        },
      );
    } catch (e) {
      if (!mounted) return;

      if (_sessionActive) {
        _handleError(e.toString());
      } else if (identical(_owner, this)) {
        _owner = null;

        setState(() {
          _starting = false;
          _isListening = false;
          _status =
              'Unable to start the microphone. Please try again.';
        });
      }
    }
  }

  Future<void> _finishSession() async {
    if (!_sessionActive || !mounted) return;

    // Prevent duplicate records.
    _sessionActive = false;
    _session++;

    _finishTimer?.cancel();

    final transcript = _finalWords.trim();
    final userId = widget.user.id;
    final onVoiceSaved = widget.onVoiceSaved;

    setState(() {
      _starting = false;
      _isListening = false;
      _finishing = true;

      _saving =
          transcript.isNotEmpty && userId != null;

      _status = _saving
          ? 'Saving your voice record...'
          : 'No completed speech was detected. Please try again.';
    });

    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {
      // Preserve the completed transcript.
    } finally {
      if (identical(_owner, this)) {
        _owner = null;
      }
    }

    if (mounted) {
      setState(() => _finishing = false);
    }

    if (transcript.isEmpty || userId == null) {
      return;
    }

    try {
      await _db.insertVoiceRecord(
        userId: userId,
        transcript: transcript,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _status =
            'Could not save the voice record. Please try again.';
      });

      debugPrint('Voice record save error: $e');

      return;
    }

    onVoiceSaved?.call();

    if (!mounted) return;

    setState(() {
      _saving = false;
      _status = 'Saved to Voice records.';
    });

    try {
      if (ModalRoute.of(context)?.isCurrent != true) {
        return;
      }

      final command = transcript.toLowerCase();

      // Preserve the existing Add Item voice command.
      if (RegExp(r'\badd\b').hasMatch(command)) {
        try {
          await _tts.speak(
            "Sure! Let's add an item.",
          );
        } catch (_) {}

        if (!mounted ||
            ModalRoute.of(context)?.isCurrent !=
                true) {
          return;
        }

        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AddItemScreen(
              user: widget.user,
            ),
          ),
        );

        if (mounted) {
          await widget.onItemAdded?.call();
        }
      } else if (
          RegExp(r'\bremind\b').hasMatch(command)) {
        // Save the command as a voice record.
        try {
          await _tts.speak(
            'I saved that in your voice records.',
          );
        } catch (_) {}
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status =
            'Voice record saved. Unable to open the requested action.';
      });

      debugPrint('Voice command action error: $e');
    }
  }

  @override
  void dispose() {
    _finishTimer?.cancel();
    _sessionActive = false;
    _session++;

    if (identical(_owner, this)) {
      _owner = null;

      unawaited(
        _speech.cancel().catchError((Object _) {}),
      );
    }

    unawaited(
      _tts.stop()
          .then<void>((_) {})
          .catchError((Object _) {}),
    );

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton(
          onPressed: _busy ? null : _listen,
          style: FilledButton.styleFrom(
            shape: const CircleBorder(),
            padding: const EdgeInsets.all(20),
            backgroundColor: _isListening
                ? Colors.red.shade700
                : MemoraTheme.primary,
            foregroundColor: Colors.white,
          ),
          child: Icon(
            _isListening
                ? Icons.stop
                : Icons.mic_none,
            size: 34,
            semanticLabel: _isListening
                ? 'Stop listening'
                : 'Start listening',
          ),
        ),

        const SizedBox(height: 12),

        Text(
          _status,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: MemoraTheme.textMuted,
            fontSize: 16,
          ),
        ),

        if (_command.isNotEmpty) ...[
          const SizedBox(height: 12),

          Text(
            _command,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MemoraTheme.textDark,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
        ],
      ],
    );
  }
}