# 先輩風メーター (senpai-wind) 🌬️

周囲の音をマイクで拾い、**「先輩風を吹かしている」発言**を検出すると、
その内容に応じて **風速 (m/s)** を算出し、風が吹くアニメーションで可視化する
Flutter アプリです。

先輩風が強いほど、風速メーターと背景アニメーションが

> **無風 → 微風 → 強風 → 暴風 → 超暴風（台風級）**

と段階的に激しくなっていきます。

| 段階 | 風速の目安 | イメージ |
| --- | --- | --- |
| 😌 無風 | 0 m/s〜 | 先輩風なし |
| 🍃 微風 | 3 m/s〜 | 軽い前置き・上から目線 |
| 🌬️ 強風 | 10 m/s〜 | それなりのマウント |
| 🌪️ 暴風 | 20 m/s〜 | 強烈なマウント連発 |
| ⛈️ 超暴風 | 32 m/s〜 | 台風級の説教 |

---

## しくみ

1. `speech_to_text` でマイク音声をリアルタイムに日本語へ文字起こし。
2. `SenpaiDetector` が文字起こし結果から「先輩風フレーズ」を検出。
   - 例: 「俺の若い頃は」「そんなことも知らないの」「常識でしょ」「だから言った」など。
   - 各フレーズに **風速への寄与 (m/s)** が重み付けされており、合算して風速を算出。
   - 同じフレーズの連発は逓減加算し、最大 45 m/s でクランプ。
3. 算出した風速から `WindLevel`（段階）を決定。
4. `WindAnimation`（`CustomPainter` のパーティクル）が風速に応じて
   線の本数・速度・傾き・舞う葉っぱを変化させる。先輩風が止むと徐々に凪に戻る。

主要ファイル:

```
lib/
├── main.dart                     # アプリのエントリポイント
├── models/
│   └── wind_level.dart           # 風速の段階（無風〜超暴風）
├── services/
│   ├── senpai_detector.dart      # 先輩風フレーズ辞書と風速算出ロジック
│   └── speech_service.dart       # マイク権限取得 + 連続音声認識
├── screens/
│   └── home_screen.dart          # メイン画面
└── widgets/
    ├── wind_animation.dart        # 風のアニメーション (CustomPainter)
    └── wind_gauge.dart            # 半円の風速ゲージ
test/
└── senpai_detector_test.dart      # 検出ロジックのユニットテスト
```

---

## セットアップ

### 1. Flutter のインストール
[Flutter 公式](https://docs.flutter.dev/get-started/install) を参照（要 Flutter 3.22 以上）。

### 2. プラットフォームフォルダの生成
このリポジトリにはアプリのソース（`lib/` など）のみが含まれています。
初回は以下で `android/` `ios/` などのプラットフォームフォルダを生成してください。

```bash
flutter create --platforms=android,ios,web .
flutter pub get
```

### 3. マイク権限の設定

音声認識・録音にはマイク権限が必要です。生成された設定ファイルに以下を追記してください。

#### Android — `android/app/src/main/AndroidManifest.xml`

`<manifest>` 直下（`<application>` の外）に追加:

```xml
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.INTERNET"/>

<!-- Android 11+ で音声認識アプリを解決するために必要 -->
<queries>
    <intent>
        <action android:name="android.speech.RecognitionService" />
    </intent>
</queries>
```

`android/app/build.gradle`（または `build.gradle.kts`）の `minSdkVersion` を **21 以上** に。

#### iOS — `ios/Runner/Info.plist`

`<dict>` 内に追加:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>周囲の先輩風（音声）を計測するためにマイクを使用します。</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>発言内容から先輩風を検出するために音声認識を使用します。</string>
```

### 4. 実行

```bash
flutter run
```

---

## 使い方

1. アプリを起動し、**「先輩風を計測する」** ボタンをタップ。
2. マイク権限を許可。
3. 周囲で先輩風な発言があると、検出フレーズが表示され、風速とアニメーションが上昇します。

> 試しに自分で「俺の若い頃はもっと大変だったぞ。そんなことも知らないの？常識でしょ。」
> と話しかけてみてください。一気に暴風が吹きます。

---

## テスト

風速算出ロジックは端末なしで検証できます。

```bash
flutter test
```

---

## カスタマイズ

- 検出フレーズと重みは `lib/services/senpai_detector.dart` の `_phraseWeights` で調整できます。
- 段階の名前・色・閾値は `lib/models/wind_level.dart` の `WindLevel` で変更できます。

## 注意

- 音声認識は端末／OS の認識エンジンに依存し、機種によりオンライン接続が必要な場合があります。
- 本アプリはエンタメ目的です。検出結果は発言者の人格を判定するものではありません。
