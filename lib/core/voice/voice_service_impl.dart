import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'voice_service.dart';

/// [speech_to_text] + [flutter_tts], русская локаль.
class VoiceServiceImpl implements VoiceService {
  VoiceServiceImpl();

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _ttsReady = false;
  bool _deliveredFinal = false;

  /// Колбэк текущей сессии; вызывается не более одного раза.
  void Function()? _onEndedWithoutResult;

  /// Сессия реально началась — отсекает запоздалый `done` от предыдущей.
  bool _sessionStarted = false;

  void _handleStatus(String status) {
    debugPrint('[Voice] STT status: $status');
    if (status == SpeechToText.listeningStatus) {
      _sessionStarted = true;
    } else if (status == SpeechToText.doneStatus && _sessionStarted) {
      _notifyEndedWithoutResult();
    }
  }

  void _notifyEndedWithoutResult() {
    final callback = _onEndedWithoutResult;
    _onEndedWithoutResult = null;
    if (!_deliveredFinal) callback?.call();
  }

  @override
  Future<bool> init() async {
    final speechOk = await _speech.initialize(
      onError: (e) {
        debugPrint('[Voice] STT error: ${e.errorMsg}');
        _notifyEndedWithoutResult();
      },
      onStatus: _handleStatus,
    );
    if (!_ttsReady) {
      await _tts.setLanguage('ru-RU');
      await _tts.setSpeechRate(0.48);
      await _tts.awaitSpeakCompletion(true);
      _ttsReady = true;
    }
    return speechOk;
  }

  @override
  Future<void> startListening(
    void Function(String text) onResult, {
    void Function(String partial)? onPartial,
    void Function()? onEndedWithoutResult,
  }) async {
    final ok = await init();
    if (!ok || !_speech.isAvailable) {
      onEndedWithoutResult?.call();
      return;
    }

    _deliveredFinal = false;
    _sessionStarted = false;
    _onEndedWithoutResult = onEndedWithoutResult;

    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        if (_deliveredFinal) return;

        final text = result.recognizedWords.trim();
        if (text.isEmpty) return;

        if (!result.finalResult) {
          onPartial?.call(text);
          return;
        }

        _deliveredFinal = true;
        debugPrint('[Voice] recognized: $text');
        onResult(text);
      },
      localeId: 'ru_RU',
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  @override
  Future<void> stopListening() async {
    await _speech.stop();
  }

  @override
  Future<void> speak(String text) async {
    if (text.isEmpty) return;
    await _tts.speak(text);
  }
}
