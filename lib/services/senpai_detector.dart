/// 検出された「先輩風フレーズ」1件分の情報。
class SenpaiHit {
  const SenpaiHit({required this.phrase, required this.weight});

  /// マッチしたフレーズ（辞書の代表表記）。
  final String phrase;

  /// このフレーズが発する風速への寄与(m/s)。
  final double weight;
}

/// 「先輩風を吹かす」発言の解析結果。
class SenpaiAnalysis {
  const SenpaiAnalysis({
    required this.windSpeed,
    required this.hits,
    required this.transcript,
  });

  /// 算出された風速(m/s)。
  final double windSpeed;

  /// マッチした先輩風フレーズの一覧。
  final List<SenpaiHit> hits;

  /// 解析対象になった文字起こしテキスト。
  final String transcript;

  bool get hasSenpaiWind => hits.isNotEmpty;

  static const SenpaiAnalysis empty =
      SenpaiAnalysis(windSpeed: 0, hits: [], transcript: '');
}

/// 文字起こしテキストから「先輩風」フレーズを検出し、風速を算出する。
///
/// 各フレーズには「先輩風の強さ」に応じた重み(m/s)が設定されている。
/// 検出されたフレーズの重みを合算し、上限でクランプしたものを風速とする。
class SenpaiDetector {
  /// フレーズ（部分一致のキーワード） -> 風速寄与(m/s)。
  ///
  /// 表記ゆれを吸収するため、ひらがな・漢字の代表的なパターンを併記する。
  static const Map<String, double> _phraseWeights = {
    // --- 強烈な先輩風（マウント） ---
    '俺の若い頃は': 14,
    'おれの若い頃は': 14,
    '私の若い頃は': 14,
    '昔はもっと': 12,
    '今の若い': 12,
    '今どきの若い': 12,
    'そんなことも知らない': 13,
    'それくらい常識': 11,
    '常識でしょ': 11,
    '常識だろ': 11,
    '社会人として': 10,
    '社会人なら': 10,
    'それは違うね': 9,
    '自分で考えろ': 11,
    'ググれ': 8,

    // --- 中くらいの先輩風 ---
    'だから言った': 9,
    '前にも言った': 9,
    '何回も言わせる': 10,
    'ちゃんと聞いて': 7,
    '言っとくけど': 8,
    '一応言っておく': 7,
    '経験上': 8,
    '経験から言う': 8,
    '俺だったら': 7,
    '私だったら': 7,
    '普通は': 6,
    '普通に考えて': 7,
    '基本的に': 5,
    'まあ': 3,

    // --- 軽い先輩風（前置き・上から目線） ---
    'アドバイスだけど': 6,
    'アドバイスすると': 6,
    '君のため': 8,
    'あなたのため': 8,
    'ていうか': 4,
    'というか': 4,
    'いやいや': 4,
    'ちなみに': 3,
    'まず': 2,
    'そもそも': 5,
    'はっきり言って': 6,
    '正直': 4,
    '念のため言うと': 5,
  };

  /// 文字起こしテキストを解析する。
  SenpaiAnalysis analyze(String transcript) {
    if (transcript.trim().isEmpty) {
      return SenpaiAnalysis.empty;
    }

    final normalized = _normalize(transcript);
    final hits = <SenpaiHit>[];
    double total = 0;

    _phraseWeights.forEach((phrase, weight) {
      final key = _normalize(phrase);
      final count = _countOccurrences(normalized, key);
      if (count > 0) {
        // 同じフレーズの連発は逓減させる（1回目満額、以降は半分）。
        final contribution = weight + weight * 0.5 * (count - 1);
        total += contribution;
        hits.add(SenpaiHit(phrase: phrase, weight: contribution));
      }
    });

    // 風速の上限でクランプ。
    final speed = total.clamp(0.0, 45.0).toDouble();
    hits.sort((a, b) => b.weight.compareTo(a.weight));

    return SenpaiAnalysis(
      windSpeed: speed,
      hits: hits,
      transcript: transcript,
    );
  }

  /// 比較用に表記を正規化する（空白除去・全角半角や大文字小文字の吸収）。
  String _normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      // 全角英数を半角へ。
      if (rune >= 0xFF01 && rune <= 0xFF5E) {
        buffer.writeCharCode(rune - 0xFEE0);
      } else if (rune == 0x3000) {
        // 全角スペースは無視（後段で空白除去）。
        continue;
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer
        .toString()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '')
        // 句読点や記号は揺れやすいので除去。
        .replaceAll(RegExp(r'[、。，．,.!！?？・…ー～~]'), '');
  }

  int _countOccurrences(String haystack, String needle) {
    if (needle.isEmpty) return 0;
    var count = 0;
    var index = haystack.indexOf(needle);
    while (index != -1) {
      count++;
      index = haystack.indexOf(needle, index + needle.length);
    }
    return count;
  }
}
