# 暁の渡り場 | Dawn Crossing

[ブラウザで遊ぶ](https://biwakonbu.github.io/boxel-games/dawn-crossing/) · [Godot プロジェクト](project/) · [ブラウザ版のファイル](https://github.com/co-routine/dawn-crossing/tree/gh-pages)

夕日に照らされた石の渡り場で、ひとりの旅人が赤いドラゴンと向き合います。歩き回って竜の羽ばたきを眺めることも、魔法で一騎打ちに挑むこともできる短いゲームです。

![旅人がドラゴンに魔法「燐光」を当てた瞬間](docs/battle.png)

## 最初の一戦

`B` で戦闘を始めます。足元を追ってくる予兆が止まった瞬間に横へ。安全な場所で `J` を押すと「燐光」が飛びます。唱えている間は動けません。自分が3回被弾する前に、ドラゴンに5回当てると勝利です。

| キー | 操作 |
| --- | --- |
| 矢印 / WASD | 旅人の移動 |
| B / J | 戦闘を始める・終える / 戦闘中に燐光を放つ |
| Space | 散策中にドラゴンを羽ばたかせる |
| T / F | 描画スタイル / 夕日と火の粉を切り替える |
| R | 最初からやり直す |

## サンプルとして読む

[旅人とドラゴンの動き](project/main.gd) は、Boxel で用意したスプライトを 480 × 270 の舞台に重ねます。[戦闘処理](project/battle.gd) は [8姿勢の時間配分](project/flare.json) から魔法の溜め、放出、命中、余韻の時刻を読みます。[光と火花](project/battle_fx.gd) が地面や柱にどう反応するかは、`surface.png` を参照するシェーダーと一緒に追えます。

## 手元で動かす

[Godot 4.8](https://godotengine.org/download/archive/4.8-stable/) の標準版で [project.godot](project/project.godot) をインポートし、F5 で起動します。素材は同梱しており、Boxel Editor は不要です。

ウィンドウを開かずに検証するには、リポジトリのルートで以下を実行します。`godot` には手元の実行ファイルのパスも指定できます。

```sh
godot --headless --path project --import
godot --headless --path project --script res://test_motion.gd
godot --headless --path project --script res://test_battle.gd
```

待機と羽ばたき、戦闘時の8姿勢、命中・回避・被弾、勝敗、再開、描画設定の切り替えを検証します。

ブラウザ版は WebGL 2 と WebAssembly を使います。タッチでは左のスティックをドラッグし、右のボタンで操作できます。標準の Web 書き出しは Godot の同じ版のエクスポートテンプレートをインストールし、`build/` を作ってから `godot --headless --path project --export-release Web` を実行します。公開版の操作パネルは [gh-pages](https://github.com/co-routine/dawn-crossing/tree/gh-pages) にあります。

## ライセンス

© 2026 Dawn Crossing contributors

| 対象 | ライセンス |
| --- | --- |
| コード、シーン、シェーダー、設定、文章 | [MIT](LICENSE) |
| ゲームの画像・スプライトと掲載画像 | [CC BY 4.0](LICENSES/CC-BY-4.0.txt) |

コードを複製・再配布するときは著作権表示と許諾文を添えてください。画像のクレジット例を示します。改変時は変更点も記載してください。

> [Dawn Crossing](https://github.com/co-routine/dawn-crossing) © 2026 Dawn Crossing contributors · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

Web 版に同梱する Godot と第三者のライブラリには[個別のライセンス](https://biwakonbu.github.io/boxel-games/dawn-crossing/credits.html)が適用されます。
