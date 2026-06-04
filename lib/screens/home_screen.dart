import 'dart:async';

import 'package:flutter/material.dart';

import '../models/wind_level.dart';
import '../services/senpai_detector.dart';
import '../services/speech_service.dart';
import '../widgets/wind_animation.dart';
import '../widgets/wind_gauge.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SpeechService _speech = SpeechService();
  final SenpaiDetector _detector = SenpaiDetector();

  SenpaiAnalysis _analysis = SenpaiAnalysis.empty;
  double _displaySpeed = 0;
  Timer? _decayTimer;

  @override
  void initState() {
    super.initState();
    _speech.onResult = _handleTranscript;
    _speech.addListener(_onSpeechChanged);
    // 風はゆっくり弱まっていく（先輩風が止んだら凪に戻る）。
    _decayTimer = Timer.periodic(const Duration(milliseconds: 400), (_) {
      if (_displaySpeed > _analysis.windSpeed) {
        setState(() {
          _displaySpeed =
              (_displaySpeed - 1.5).clamp(0.0, WindLevel.maxSpeed).toDouble();
        });
      }
    });
  }

  void _onSpeechChanged() => setState(() {});

  void _handleTranscript(String text, bool isFinal) {
    final analysis = _detector.analyze(text);
    setState(() {
      _analysis = analysis;
      if (analysis.windSpeed > _displaySpeed) {
        _displaySpeed = analysis.windSpeed;
      }
    });
  }

  Future<void> _toggleListening() async {
    if (_speech.status == ListeningStatus.listening) {
      await _speech.stop();
    } else {
      await _speech.start();
      if (_speech.status == ListeningStatus.denied && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('マイクの権限が必要です。設定から許可してください。'),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _decayTimer?.cancel();
    _speech.removeListener(_onSpeechChanged);
    _speech.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final level = WindLevel.fromSpeed(_displaySpeed);
    final listening = _speech.status == ListeningStatus.listening;

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 800),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF0D1B2A),
              Color.lerp(const Color(0xFF1B263B), level.color, 0.25)!,
            ],
          ),
        ),
        child: Stack(
          children: [
            // 背面の風アニメーション。
            Positioned.fill(
              child: WindAnimation(
                windSpeed: _displaySpeed,
                color: level.color,
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 8),
                              const Text(
                                '先輩風メーター',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                '周囲の「先輩風」を風速で可視化',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: Colors.white60, fontSize: 13),
                              ),
                              const Spacer(),
                              WindGauge(windSpeed: _displaySpeed, level: level),
                              const SizedBox(height: 12),
                              _LevelBadge(level: level),
                              const Spacer(),
                              _TranscriptCard(
                                analysis: _analysis,
                                transcript: _speech.transcript,
                                listening: listening,
                              ),
                              const SizedBox(height: 16),
                              _MicButton(
                                listening: listening,
                                onPressed: _toggleListening,
                                color: level.color,
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});

  final WindLevel level;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Container(
            key: ValueKey(level),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              color: level.color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: level.color, width: 2),
            ),
            child: Text(
              '${level.emoji}  ${level.label}',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: level.color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          level.description,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }
}

class _TranscriptCard extends StatelessWidget {
  const _TranscriptCard({
    required this.analysis,
    required this.transcript,
    required this.listening,
  });

  final SenpaiAnalysis analysis;
  final String transcript;
  final bool listening;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                listening ? Icons.hearing : Icons.hearing_disabled,
                size: 16,
                color: Colors.white54,
              ),
              const SizedBox(width: 6),
              Text(
                listening ? '聞き取り中…' : '停止中',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            transcript.isEmpty ? 'まだ何も聞こえていません。' : transcript,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
          if (analysis.hits.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: analysis.hits.take(6).map((hit) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '「${hit.phrase}」+${hit.weight.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.orangeAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({
    required this.listening,
    required this.onPressed,
    required this.color,
  });

  final bool listening;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: listening ? Colors.redAccent : color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        icon: Icon(listening ? Icons.stop : Icons.mic),
        label: Text(
          listening ? '計測を停止' : '先輩風を計測する',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
