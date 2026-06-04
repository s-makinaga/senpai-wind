import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// マイク入力の状態。
enum ListeningStatus { idle, listening, unavailable, denied }

/// マイクから周囲の音声を拾い、リアルタイムに文字起こしを提供するサービス。
///
/// [speech_to_text] をラップし、権限取得・連続リスニングの再開などの
/// 面倒な部分を吸収する。
class SpeechService extends ChangeNotifier {
  final SpeechToText _speech = SpeechToText();

  ListeningStatus _status = ListeningStatus.idle;
  ListeningStatus get status => _status;

  String _transcript = '';

  /// 直近に認識された（確定 or 途中の）テキスト。
  String get transcript => _transcript;

  /// 文字起こしが更新されるたびに呼ばれるコールバック。
  ///
  /// 第2引数 isFinal は、その認識結果が確定したかどうか。
  void Function(String text, bool isFinal)? onResult;

  bool _initialized = false;
  bool _keepListening = false;

  /// 音声認識エンジンを初期化し、マイク権限を取得する。
  Future<bool> initialize() async {
    if (_initialized) return true;

    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      _setStatus(ListeningStatus.denied);
      return false;
    }

    _initialized = await _speech.initialize(
      onStatus: _handleStatus,
      onError: (error) {
        debugPrint('SpeechService error: ${error.errorMsg}');
        // ネットワーク/無音などのエラー時は連続モードなら再開を試みる。
        if (_keepListening) {
          _restartSoon();
        }
      },
    );

    if (!_initialized) {
      _setStatus(ListeningStatus.unavailable);
    }
    return _initialized;
  }

  /// 連続リスニングを開始する。
  Future<void> start() async {
    final ok = await initialize();
    if (!ok) return;

    _keepListening = true;
    await _listen();
  }

  /// リスニングを停止する。
  Future<void> stop() async {
    _keepListening = false;
    await _speech.stop();
    _setStatus(ListeningStatus.idle);
  }

  Future<void> _listen() async {
    if (!_keepListening) return;
    if (_speech.isListening) return;

    await _speech.listen(
      onResult: (result) {
        _transcript = result.recognizedWords;
        notifyListeners();
        onResult?.call(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        localeId: 'ja_JP',
        partialResults: true,
        listenMode: ListenMode.dictation,
        cancelOnError: false,
        // できるだけ長く拾い続ける。
        listenFor: const Duration(minutes: 5),
        pauseFor: const Duration(seconds: 4),
      ),
    );
    _setStatus(ListeningStatus.listening);
  }

  void _handleStatus(String status) {
    debugPrint('SpeechService status: $status');
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      // 連続モードなら自動再開して拾い続ける。
      if (_keepListening) {
        _restartSoon();
      } else {
        _setStatus(ListeningStatus.idle);
      }
    }
  }

  void _restartSoon() {
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (_keepListening) _listen();
    });
  }

  void _setStatus(ListeningStatus status) {
    if (_status == status) return;
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _keepListening = false;
    _speech.stop();
    super.dispose();
  }
}
