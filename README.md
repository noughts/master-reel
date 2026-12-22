# Master Reel（master-reel）

macOS の VideoToolbox に入っている AI 超解像（`VTSuperResolutionScaler`）を使って、動画を高解像度化する CLI です。
848x480 の動画なら 3392x1920 に、縦横それぞれ 4 倍に拡大します。

## 必要な環境

- macOS 26 以降の Apple シリコン Mac（macOS 27.0.1 / M5 で動作を確認）
- ビルドには Xcode 26 以降（Swift 6.2 以降）
- 超解像の ML モデルは OS が管理しています。未取得の場合は初回実行時に自動でダウンロードされ、進捗が表示されます。

## ビルド

```bash
swift build -c release
```

実行ファイルは `.build/release/master-reel` にできます。

## 使い方

```bash
.build/release/master-reel 入力.mp4 出力.mp4
```

- 出力のコンテナ形式は拡張子（`.mov` / `.mp4` / `.m4v`）で決まります。
- 出力ファイルが既にある場合は上書きせず、エラーで終了します。
- 処理中は標準エラーに進捗（割合・処理済みフレーム数・速度・残り時間）を表示します。
- 同じ進捗をメニューバーの歯車にも出します（後述の「メニューバーの進捗」を参照）。
- 中止されたときは書きかけの出力を消し、終了コード 130 で終わります。

### オプション

| オプション | 説明 |
|---|---|
| `-h`, `--help` | ヘルプを表示します |

## Finder の右クリックから使う

```bash
QuickAction/install.sh
```

リリースビルドを行い、クイックアクション「MasterReelで超解像」（`Master Reel.workflow`）を `~/Library/Services` にインストールします。
再実行すると、ビルドし直したものに置き換わります。

- Finder で動画を右クリックし、「クイックアクション」→「MasterReelで超解像」を選ぶと実行されます。
- 出力は入力と同じフォルダに `元の名前-4x.拡張子` として書き出します。
  - 拡張子が `.mov` / `.mp4` / `.m4v` 以外の入力は `.mov` で書き出します。
  - 同じ名前のファイルがあれば `元の名前-4x 2.拡張子` のように番号を付けます。
- 完了・失敗は通知で知らせます。集中モード中はバナーが出ず、通知センターに残ります。
- 処理中の進捗はメニューバーの歯車で確かめられます（後述の「メニューバーの進捗」を参照）。歯車の × で中止すると、まだ処理していない動画も含めて止め、「キャンセルしました」と通知します。
- Automator の実行はすぐに終わり、処理は裏で続きます。
- 入力の上限は 1920x1080 です（縦長の 1080x1920 などは非対応）。
- 「デスクトップ」「書類」「ダウンロード」の動画で初めて使うときは、フォルダへのアクセス許可を求めるダイアログが出ます。
- アンインストールするには `~/Library/Services/Master Reel.workflow` を削除します。

| ファイル | 役割 |
|---|---|
| `QuickAction/install.sh` | ビルドし、`Master Reel.workflow` をインストールする |
| `QuickAction/Master Reel.workflow/Contents/Info.plist` | メニュー名と、表示する条件（Finder で動画を選んだとき） |
| `QuickAction/Master Reel.workflow/Contents/document.wflow` | Automator のワークフロー本体。`run-quick-action` を裏で呼ぶだけ（Automator 側の「0% 完了」が歯車に残るのを避けるため） |
| `QuickAction/Master Reel.workflow/Contents/Resources/run-quick-action` | 出力名を決めて `master-reel` を実行し、結果を通知する。中止されたら残りの動画を処理しない |

## メニューバーの進捗

処理中は、メニューバーに歯車のアイコンが出ます。クリックすると、次のように表示されます。

- 入力ファイル名
- 「超解像中 (36%  残り約 2:20)」のような割合と残り時間
- 中止ボタン（×）。押すと、処理中のフレームが終わったところで止まります。

この歯車は、AppleScript の進捗表示にも使われるシステムの ScriptMonitor です。公開されていないキー名で進捗を渡しているため、今後の macOS で表示されなくなる可能性があります。その場合も処理そのものは続きます。

## 超解像の動作仕様

VideoToolbox の `VTSuperResolutionScaler` を動画モード（`inputType: .video`、`submissionMode: .sequential`）で実行します。

- 前のフレームの入力と超解像結果を参照して処理するため、フレーム間のちらつきが抑えられます。
- 入力の上限は **1920x1080** です。縦長の入力（1080x1920 など）は受け付けません。
- 速度の目安（M5）: 5 秒・848x480 の動画で約 27 秒。

## 出力

- **映像**:
  - HEVC Main10 で書き出します。
  - 超解像の出力は 16 bit 浮動小数なので、階調を保てる 10 bit で書き出します。
  - 色空間（BT.709、HLG / BT.2020 など）と回転情報は入力から引き継ぎます。
  - フレームの時刻は入力のタイムスケールで書き出します。
- **音声**: 再エンコードせず、そのままコピーします。

## 開発

```bash
swift test
```

| テスト | 内容 |
|---|---|
| `ArgumentsTests` | 引数の解析 |
| `EncodingSettingsTests` | 出力形式・エンコード設定 |
| `ProgressTests` | 進捗表示の文字列（ターミナルとメニューバー） |
| `SuperResolutionTests` | 実際に VideoToolbox で超解像する統合テスト。`Tests/MasterReelTests/Fixtures` の小さな動画を使う |

`SuperResolutionTests` は、超解像に対応していない Mac では自動でスキップされます。

### ソースの構成

| ファイル | 役割 |
|---|---|
| `main.swift` | エントリポイント。引数を解析して実行し、終了コードを返す |
| `Arguments.swift` | 引数の解析とヘルプ文 |
| `SuperResolution.swift` | 動画の読み込み・超解像・書き出し |
| `EncodingSettings.swift` | 出力のコンテナ形式とエンコード設定 |
| `Progress.swift` | 進捗の割合・残り時間と、進捗表示の文字列を作る |
| `MenuBarProgress.swift` | メニューバーの歯車（ScriptMonitor）に進捗を出す |
