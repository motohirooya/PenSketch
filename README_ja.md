# PenSketch

QField 用プラグイン集(motohirooya)

English: [README.md](README.md)

## インストール

QField の 設定 → プラグイン →「URLからプラグインをインストール」に下の URL を入れ、有効にします。更新するときも同じ URL からインストールし直します。

| | プラグイン | バージョン | インストール URL |
| --- | --- | --- | --- |
| <img src="images/pen-sketch-icon.svg" width="32" alt=""> | Pen Sketch | 1.49 | `https://raw.githubusercontent.com/motohirooya/PenSketch/main/dist/pen-sketch.zip` |
| <img src="images/vertex-tuner-icon.svg" width="32" alt=""> | Vertex Tuner | 2.22 | `https://raw.githubusercontent.com/motohirooya/PenSketch/main/dist/vertex-tuner.zip` |

## <img src="images/pen-sketch-icon.svg" width="28" alt=""> Pen Sketch

ペンで描いた点・線・面を、属性フォームなしでそのまま地物として保存します。値マップの種別の選択と、ペンで囲んだ範囲選択もできます。

- バージョン: 1.49
- 説明: [pen-sketch](pen-sketch/README_ja.md)

## <img src="images/vertex-tuner-icon.svg" width="28" alt=""> Vertex Tuner

選択したライン・ポリゴンの頂点を調整します。プレビューを見ながら、全頂点を通るベジェ曲線で点を挿入する、頂点を間引く、頂点を動かす・足す・消す(スナップ可)、まとめて移動・拡大縮小・回転ができます。

- バージョン: 2.22
- 説明: [vertex-tuner](vertex-tuner/README_ja.md)

## サンプルプロジェクト

QField でプロジェクトを URL からインポートすると試せます。

| サンプル | 内容 | URL |
| --- | --- | --- |
| Twemoji クリスマス | クリスマスの絵文字 31 種類を、ポイント・ライン・ポリゴンのシンボルにしたもの。背景は Natural Earth | `https://raw.githubusercontent.com/motohirooya/PenSketch/main/samples/twemoji-christmas-sample.zip` |
| Twemoji お正月 | 日本のお正月と海外の新年の絵文字 30 種類を、ポイント・ライン・ポリゴンのシンボルにしたもの。背景は Natural Earth | `https://raw.githubusercontent.com/motohirooya/PenSketch/main/samples/twemoji-newyear-sample.zip` |
| 動作確認用 | ポイント・ライン・ポリゴン(Multi も)のレイヤと、種別の値マップ | `https://raw.githubusercontent.com/motohirooya/PenSketch/main/samples/sampleproject.zip` |

絵文字: [Twemoji](https://github.com/jdecked/twemoji)(Copyright (c) 2014–2021 Twitter, (c) 2022–present Jason Sofonia & Justine De Caires、[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/))。背景: [Natural Earth](https://www.naturalearthdata.com/)(パブリックドメイン)。

## ライセンス

MIT License([LICENSE](LICENSE))
