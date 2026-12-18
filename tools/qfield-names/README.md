# QField 新版での依存名チェック

QField の新しい版に、Pen Sketch(ps)と Vertex Tuner(vt)が使っている QField 内部の名前が残っているかを、ソースで調べる仕組みです。動きが同じかまでは分かりません。
プラグインは QField の内部(objectName、QML のプロパティ、C++ の Q_INVOKABLE など)に頼っているため、
それらが消えたり名前が変わったりすると動かなくなります。

## 中身

- `checks.toml` … ps / vt が使っている QField 内部の要素の一覧(どのファイルで、どの形で探すか)
- `check.py` … QField のソースを調べて、見つからないものを Markdown で報告する(Python 3.11 以上、追加のライブラリ不要)
- `manual-checklist.md` … 実機で確かめる項目(Issue のコメントに貼られる)
- `.github/workflows/qfield-names.yml` … GitHub Actions

## いつ動くか

| きっかけ | 調べる版 | 結果 |
|---|---|---|
| 毎日 6:00 JST | QField の最新リリース | その版の結果がまだ無ければ、報告と実機の確認項目を固定 Issue「QField 新版での依存名チェック」(ラベル `qfield-names`)にコメントで追記する |
| 手動(Actions の Run workflow) | 指定した版(空なら最新) | 同じ Issue に追記する(同じ版でも追記) |
| dev への push / PR(main.qml か本仕組みを変えたとき) | 最新リリース | 見つからないものがあれば失敗。結果は実行の Summary |

毎日の実行と手動の実行は、GitHub の仕様で **既定ブランチ(main)にこのワークフローがあるときだけ** 動きます。

## 手元で動かす

```sh
git clone --depth 1 --branch v4.4.1 https://github.com/opengisch/QField.git /tmp/qfield
python3 tools/qfield-names/check.py --qfield /tmp/qfield --version v4.4.1
```

## プラグインを直したら

QField の新しい内部の要素を使い始めたら `checks.toml` に足してください。
`findItemByObjectName("...")` で探す名前が一覧に無いときは、報告の「注意」に出ます。
実機で全部確かめた版は `baseline` に書きます(報告に差分のリンクが出ます)。

## 分かること・分からないこと

- 分かる: 名前の削除・改名、ファイルの改名(「ファイルが見つからない」と出る)
- 分からない: 名前は同じで動きや引数が変わったこと、画面の重なり順など見た目の変化。これは実機で確認します

固定 Issue は最初の実行で自動で作られます。閉じられていても、次の結果を追記するときに開き直します。
