// ============================================================
// 名称: Pen Sketch
// Author: motohirooya
// License: MIT
// Version: 1.52
// 対象: QField (iOS App Store 版 / iPad + Apple Pencil 互換ペン、iPhone で確認)
//
// 概要:
//   Pen Auto Split(ペンで線)と Point Stamp(ペンで点)を統合したプラグイン。
//   ツールバーのペンのボタンでオンにし、画面の下の帯でレイヤを選んで、ペン(または指)で地図に描くと、
//   属性フォームを開かずにそのまま地物として保存する。
//   - ポイント: ペンが触れた最初の1点に点を置く(ペンが少し動いても1点だけ)
//   - ライン : ペンを離した瞬間に線を確定する。次に書いた線は新しい地物になる
//   - ポリゴン: ペンを離した瞬間に始点と終点を結んで確定する。自己交差していれば保存しない
//   - 範囲選択: ペンで囲んだ範囲と少しでも重なる地物を選択する(編集・削除は QField の機能で行う)
//   種別フィールド(値マップ)を選ぶと、地図の左に種別ボタンが出て、選んだ値を書き込む。
//   「(種別なし)」を選ぶと、種別ボタンを出さずに地物だけを作る。
//   表示は QField の言語設定が日本語なら日本語、それ以外は英語。
//
// 使い方:
//   1. QField の 設定 → プラグイン →「URLからプラグインをインストール」で
//      このプラグインの zip の URL を入れてインストールし、有効にする
//   2. 初めて使うときは、ツールバーのペンのボタンを押して「ペンを使用する」をオンにするか決める(初期値オフ=指でも描ける)
//   3. ペンのボタンのタップでオン・オフ、長押しで共通の設定(入力方法、デバッグログ)。オンの間、画面の下に帯が出る
//   4. 帯は左から 描く / 範囲選択 / レイヤ名(タップで一覧から切り替え) / レイヤの設定。描く形はレイヤの種類で決まる
//   5. 値マップ付きの TYPE フィールドがあるレイヤは、そのまま一覧に出る。無いレイヤは「隠す」が初期値で、
//      レイヤの設定で「種別なし」か別のフィールドに変えると一覧に出て描けるようになる
//   6. 描く(「ペンを使用する」オンはペンで描き指で地図を動かす。オフは指でも描け、2本指で地図を動かす)
//
// 前提:
//   - ポイントの出力先は Point / MultiPoint、ラインは LineString / MultiLineString、
//     ポリゴンは Polygon / MultiPolygon
//     (Z/M付きは 0 を補う)
//   - 出力先に「マークアップ: コレクション名」を選ぶと、QField 4.4 のそのマークアップのコレクションに保存する(v1.39)。
//     コレクションが無いときは「マークアップ(新しいコレクション)」で「Pen Sketch」を作る(v1.36 で実機確認)。色は画面左の一覧(10色)から選ぶ(v1.40)
//   - 他の属性は入力しないので、NOT NULL などの制約は既定値で満たしておくこと
//   - 座標はプロジェクトCRSで取得する。レイヤCRSが違う場合は変換を試みる(この部分は実機未確認)
//   - 出力先と種別の設定はプロジェクトごと・レイヤごとに記憶する(QtCore の Settings)
//
// 履歴(主なもの。全部の履歴は README.md):
//   2026-12-27 v1.52 帯を出したままプラグインを入れ直すと、縮尺と方位が上がったまま戻らなかったのを直した
//   2026-12-26 v1.51 帯を画面の一番下に置き、QField の縮尺を帯の上に動かす(QField の編集モードと同じ並び)
//   2026-12-26 v1.50 地図を回転すると出る QField の方位のボタンが帯に重なったので、帯が出ている間は帯の上に動かす
//   2026-12-26 v1.49 帯に Vertex Tuner のボタンを出す(入っているときだけ。Vertex Tuner v2.21 以降なら、パネルが開いている間は帯を隠す)。
//                    レイヤの一覧が開いているとき、帯をもう一度押すと閉じる。帯をペンで押すと範囲選択の結果が消えるのを直した
//   2026-12-26 v1.48 画面の下に今のレイヤ名の帯を出し、タップで一覧から出力先を切り替える(#34)。ツールバーのボタンは1つにする。
//                    種別の設定(隠す・種別なし・フィールド)はレイヤごとに覚える
//   2026-12-25 v1.47 QField の地物の一覧(「選択した地物を処理」を含む)のパネルの上では描かない(#33)
//   2026-12-23 v1.46 共通の設定「種別ボタンの表示」を 文字だけ / 絵と文字 / 絵だけ から選ぶ(絵と文字は、文字の幅を文字だけと同じにしてボタンを広げる)
//   2026-12-18 v1.45 コードの整理(使っていない関数を消し、編集モードの判定と言語の判定を1つにまとめた。動きは同じ)
//   2026-12-18 v1.44 ツールをオンにすると、開いている Vertex Tuner のパネルを閉じる(Vertex Tuner v2.15 以降)
//   2026-12-17 v1.43 ツールがオンのまま設定画面を開くと、ペンの操作を描画用の層が取って項目を押せず、後ろの地図に描いていたのを直した
//                    (設定画面を開いている間は描画用の層を止める。デバッグ版 v1.43 の実機ログで確認)
//   2026-12-17 v1.42 範囲選択の「出力先」がマークアップのとき、そのマークアップを選ぶ。マークアップは WGS84 として変換する。
//                    マークアップに描く前に、開いている地物の一覧を閉じる(vt のあと描くと QField が落ちた。デバッグ版 v1.42〜v1.42.2 で実機確認)
//   2026-12-16 v1.41 コードの整理(保存とツールのオンで、レイヤとマークアップの分かれ道を1か所にまとめた。動きは同じ)
//   2026-12-16 v1.40 出力先に QField 4.4 のマークアップ(コレクションごと)を選べる。色は画面左の一覧(10色)から選ぶ
//                    (デバッグ版 v1.36〜v1.39.2 で実機確認。種別ボタンの一覧はマークアップの線より上に出す)
//   2026-12-14 v1.35 ペンでスクロール中と慣性で動いている間は、一覧の指用のスクロール(Flickable)を止めておく(離した後の引っかかり対策)
//   2026-12-14 v1.34 ペンを離した瞬間の引っかかりを減らす(離す直前の速さを、平均ではなく直近の動きを重く見て求める)
//   2026-12-14 v1.33 ペンの慣性スクロールを画面の描画に合わせたアニメーションにして、引っかかる動きをなくす
//   2026-12-14 v1.32 ペンの慣性スクロールを自前で動かす(v1.31 の Flickable.flick() では止まったままだった、実機ログ)
//   2026-12-14 v1.31 ペンで種別ボタンの一覧をはらったときも、指と同じように慣性でスクロールを続ける(#12)
//   2026-12-13 v1.30 種別ボタンの一覧をペンでもスクロールできるようにした(#12)
//   2026-12-12 v1.29 デバッグログの先頭に OS・QField の版・画面の大きさなどを出す(#26)
//   2026-12-12 v1.28 種別ボタンの一覧を、iPhone 横向きのノッチ(画面の安全領域)の内側に出す(#12)
//   2026-12-12 v1.27 ログの文を英語の固定文にした(画面の言葉は今までどおり日英)
//   2026-12-12 v1.26 Vertex Tuner のパネルを開くと、Pen Sketch のツールをオフにする(Vertex Tuner の「移動」を描画用の層が横取りしないように)
//   2026-12-12 v1.25 ツールがオンのとき、ほかのプラグインのボタン(Vertex Tuner など)もペンで押せるようにした
//   2026-12-11 v1.24 ライン・ポリゴンに「頂点を置く」描き方。描いている間は 確定・1つ戻る・破棄 のボタンだけにする(#19)
//   2026-12-11 v1.23 編集モードではツールのボタンをグレーにし、オンのツールはオフにする。押すと「編集モードでは使用できません」(#16)
//   2026-12-10 v1.22 QField が編集モードのときは、メッセージを出して地物の追加と範囲選択をしない(判定は stateMachine.state === "digitize")
//   2026-12-10 v1.21 ペンのタップ(ポイントの配置、ライン・ポリゴンでのタップ)で QField が開く地物の一覧を、
//                    開いたら閉じる(v1.17〜v1.20 はデバッグ版での試行)
//   2026-12-10 v1.16 ツールがオンのとき、プラグインのボタンをペンで押すと描かずにボタンの操作(タップ・長押し)にする。
//                    ツールがオフのときは、ボタンに足したペン用の TapHandler で受ける(v1.13)
//   2026-12-10 v1.11 初回の設定画面にも、共通の設定と同じ項目(種別ボタンに絵を出す)を出す
//   2026-12-10 v1.10 初回の設定が済むまでは、折りたたみボタンを閉じた絵(▼)にする
//   2026-12-10 v1.9  折りたたみボタンで展開するとき、選んでいたツールを解除する(#15)
//   2026-12-09 v1.8  初回の設定が済むまでは折りたたみボタンだけを出す(#14)
//   2026-12-09 v1.7  入力方法を「ペンを使用する」のチェックボックスに変更(初期値オフ=指でも描ける)(#14)
//   2026-12-09 v1.6  ラインのアイコンを曲線に変更(#13)
//   2026-12-09 v1.5  種別ボタンにシンボルの絵を出すオプション(#6)
//   2026-12-09 v1.1  範囲選択で、選択し直す前に地物の一覧を空にして閉じる
//   2026-12-09 v1.0  通常版(デバッグログの画面は共通の設定に残す)
//   2026-12-07〜09 v0.1〜v0.20 Pen Auto Split と Point Stamp を統合し、ポリゴン・範囲選択・
//                    折りたたみボタン・英語表示などを追加
//
// 実機で分かった注意点(コードの該当箇所にも説明あり):
//   - metadata.txt の値に半角カンマがあると一覧として読まれ、説明が消える(カンマを使わず引用符で囲む)
//   - レイヤの表示は切り替えない(親グループの他のレイヤまで表示になるため)
// ============================================================

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.qfield
import org.qgis
import Theme

Item {
  id: plugin

  property var mainWindow: iface.mainWindow()
  property var mapCanvas: iface.mapCanvas()
  // 地図の入れ物(mapCanvasContainer)。QField 4.4 のマークアップの線は、地図(iface.mapCanvas())の兄弟として
  // 後から置かれるため、地図の子にした種別ボタンの一覧がその下に隠れた(v1.39.1 の実機)。一覧はこの入れ物の子にする。
  // 見つからなければ今までどおり地図(v1.39.2)。
  property var mapContainer: {
    var c = null;
    try { c = iface.findItemByObjectName("mapCanvasContainer"); } catch (e) {}
    return c ? c : mapCanvas;
  }

  // ---- モード ----
  // "" = オフ / "point" / "line"
  property string mode: ""

  // ---- 形ごとの設定(プロジェクトごとに記憶する) ----
  // layer: 出力先レイヤ名(""=未選択) / field: 種別フィールド名(""=種別なし)
  // typeValue: 最後に選んだ種別の値 / items: 種別の一覧 / sel: 選んでいる種別の番号
  property var cfg: ({
    point: { layer: "", field: "", typeValue: "", items: [], sel: -1 },
    // draw: 描き方 "free"(フリーハンド)/ "vertex"(頂点を置く、#19)
    line:  { layer: "", field: "", typeValue: "", items: [], sel: -1, draw: "free" },
    polygon: { layer: "", field: "", typeValue: "", items: [], sel: -1, draw: "free" },
    // 範囲選択: target "output"=最後に使った描画モードの出力先 / "layer"=layer で選んだレイヤ
    select: { target: "output", layer: "", items: [], sel: -1, field: "" }
  })

  property string lastDrawMode: "point"   // 今のレイヤの形。描くときと、範囲選択で「出力先」を使うときに使う

  // ---- レイヤ名の帯(#34、v1.48) ----
  // barOn: Pen Sketch がオン(帯が出ている)か。mode とは別で、描く・範囲選択のどちらも選んでいない状態がある
  property bool barOn: false
  // 帯に出すレイヤ(refreshBar で更新)。barName が "" なら未選択
  property string barKind: "point"
  property string barName: ""
  property string barLabel: ""

  // ---- 共通の設定(端末ごとに記憶する) ----
  property string inputMode: "finger"     // "pen"(ペンを使用する) / "finger"(指でも描く、初期値)
  property bool inputModeSet: false       // 入力方法を一度でも設定したか(未設定なら初回の設定画面を出す)
  // 指でも描けるか
  property bool fingerAllowed: inputMode === "finger"

  // ログ用の英語名(ログは英語の固定文。v1.27)
  function modeName(m) {
    return m === "point" ? "Point" : m === "line" ? "Line" : m === "polygon" ? "Polygon" : m === "select" ? "Select" : "None";
  }
  function inputModeName(m) { return m === "finger" ? "finger too" : "pen"; }

  // 種別ボタンの表示用(今のモードの設定を写したもの)
  // 画面の安全領域の左の余白(ノッチ)。QField の mainWindow.sceneLeftMargin(無い版では 0)
  property real leftSafeMargin: {
    try { var v = Number(mainWindow.sceneLeftMargin); return isNaN(v) ? 0 : v; } catch (e) { return 0; }
  }
  onLeftSafeMarginChanged: log("Left safe-area margin: " + leftSafeMargin + " (sceneLeftMargin=" + safe(function() { return mainWindow.sceneLeftMargin; }) + ")")
  property real topSafeMargin: { try { var v = Number(mainWindow.sceneTopMargin); return isNaN(v) ? 0 : v; } catch (e) { return 0; } }
  property real rightSafeMargin: { try { var v = Number(mainWindow.sceneRightMargin); return isNaN(v) ? 0 : v; } catch (e) { return 0; } }
  property real bottomSafeMargin: { try { var v = Number(mainWindow.sceneBottomMargin); return isNaN(v) ? 0 : v; } catch (e) { return 0; } }
  // 設定画面のどれかを開いているか(v1.43)。レイヤの一覧も含む(v1.48)
  property bool dialogOpen: settingsDialog.visible || commonDialog.visible || debugDialog.visible || layerPopup.visible
  property var typeItems: []
  property int selectedIndex: -1
  property bool showPalette: false   // 種別フィールドがある(「種別なし」でない)モードのとき true
  // 共通の設定: 種別ボタンの表示(端末ごとに記憶、v1.46)。"text" 文字だけ / "both" 絵と文字 / "icon" 絵だけ
  property string symbolStyle: "text"
  property bool showSymbols: symbolStyle !== "text"   // 種別ボタンにシンボルの絵を出すか
  // 絵だけのボタンにするとき true(「絵だけ」で全部の種別に絵があるとき。横幅を狭くする)
  property bool iconOnly: false
  // 絵と文字を並べるとき true。文字の幅を「文字だけ」と同じにするため、ボタンを絵の分だけ広げる(v1.46)
  property bool iconAndText: false
  function symbolStyleName(st) { return st === "both" ? "symbol and text" : (st === "icon" ? "symbol only" : "text only"); }

  property real minPixelStep: 2   // ラインで、これより短い移動は頂点にしない(px)

  // ---- 書いている線 ----
  // 各要素: { x, y (プロジェクトCRS), pt (QgsPoint), sx, sy (画面座標) }
  property var pendingVertices: []

  // ---- 頂点を置いて描く(#19) ----
  // vertexMode: 今のツールが「頂点を置く」のライン/ポリゴンか。vertexCount: 置いた頂点の数
  // 頂点が1つでもあれば、ツールバーは 確定 / 1つ戻る / 破棄 の3つだけにする(ツールを変えさせない)
  property bool vertexMode: false
  property int vertexCount: 0
  property bool drawingVertices: vertexMode && vertexCount > 0
  property int vertexMin: mode === "polygon" ? 3 : 2

  // ---- デバッグログ ----
  property var logLines: []

  function log(msg) {
    var d = new Date();
    var ts = ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2) + ":" +
             ("0" + d.getSeconds()).slice(-2) + "." + ("00" + d.getMilliseconds()).slice(-3);
    logLines.push(ts + " " + msg);
    if (logLines.length > 400) logLines.splice(0, logLines.length - 400);
    try { iface.logMessage("[PenSketch] " + msg); } catch (e) {}
  }

  // ログの先頭に毎回付ける端末と QField の情報(#26、v1.29)。英語の固定文。取れない値は "n/a"。
  // 機種名と OS の版は QField・Qt から取れないので、画面の大きさ・倍率・安全領域で代わりにする。
  // Qfield は QField 4.x の org.qfield.core のシングルトン(4.4.1 のソースで確認、実機未確認)。
  function envHeader() {
    function g(fn) { try { var v = fn(); return (v === undefined || v === null || v === "") ? "n/a" : String(v); } catch (e) { return "n/a"; } }
    var rev = g(function() { return Qfield.gitRevision.substr(0, 7); });
    return [
      "--- Pen Sketch v1.52 ---",
      "OS: " + g(function() { return Qt.platform.os; }),
      "QField: " + g(function() { return Qfield.versionString; }) + " (" + g(function() { return Qfield.version; }) + ", " + rev + ")",
      "Qt: " + g(function() { return Qfield.qtVersion; }) + " / QGIS: " + g(function() { return Qfield.qgisVersion; }),
      "Screen: " + g(function() { return Screen.width; }) + "x" + g(function() { return Screen.height; }) +
        " @" + g(function() { return Screen.devicePixelRatio; }) + "x, " + g(function() { return Screen.pixelDensity.toFixed(1); }) + " px/mm" +
        ", model=" + g(function() { return Screen.model; }) + ", maker=" + g(function() { return Screen.manufacturer; }),
      "Window: " + g(function() { return mainWindow.width; }) + "x" + g(function() { return mainWindow.height; }) +
        ", safe area T/B/L/R=" + g(function() { return mainWindow.sceneTopMargin; }) + "/" + g(function() { return mainWindow.sceneBottomMargin; }) +
        "/" + g(function() { return mainWindow.sceneLeftMargin; }) + "/" + g(function() { return mainWindow.sceneRightMargin; }),
      "Language: " + g(function() { return Qt.uiLanguage; }) + " / " + g(function() { return Qt.locale().name; }),
      "---"
    ].join("\n");
  }

  function toast(msg) {
    try { mainWindow.displayToast(msg); } catch (e) { log("toast failed: " + e); }
  }

  // ---- 表示言語(日本語 / 英語) ----
  // QField の言語設定が日本語なら日本語、それ以外は英語。
  property bool isJa: true
  function tl(ja, en) { return isJa ? ja : en; }   // (t だとローカル変数 t と衝突するため tl)

  // 言語を読む。実機では QField の設定値 customLanguage が読めた(v0.17)。読めなければ Qt の言語。
  // QField で言語を変えてもプラグインは読み直されないので、起動時とボタンを押したときなどに呼んで反映する。
  property string langCode: "\u0000"   // 起動時に必ず一度判定するため、ありえない値から始める

  function refreshLanguage() {
    var lang = "";
    try { lang = String(settings.value("customLanguage", "") || ""); } catch (e) {}
    if (lang === "") { try { lang = String(Qt.uiLanguage || ""); } catch (e1) {} }
    if (lang === "") { try { lang = String(Qt.locale().uiLanguages[0] || ""); } catch (e3) {} }
    if (lang === "") { try { lang = String(Qt.locale().name || ""); } catch (e2) {} }
    if (lang === langCode) return;
    langCode = lang;
    isJa = lang.toLowerCase().indexOf("ja") === 0;
    log("Language: " + (isJa ? "Japanese" : "English") + " (" + lang + ")");
  }

  function modeLabel(m) {
    return m === "point" ? tl("ポイント", "Point") : m === "line" ? tl("ライン", "Line") :
           m === "polygon" ? tl("ポリゴン", "Polygon") : m === "select" ? tl("範囲選択", "Select") : tl("なし", "None");
  }

  function safe(fn) {
    try { var v = fn(); return (v === undefined || v === null) ? "n/a" : String(v); }
    catch (e) { return "n/a (" + e + ")"; }
  }


  // ---- WKB 型の判定 ----
  // 25D フラグを外し、千の位を除いた基本型(1=Point, 2=LineString, 4=MultiPoint, 5=MultiLineString)。
  function wkbBase(t) {
    var n = Number(t);
    if (n >= 0x80000000) n -= 0x80000000;
    return n % 1000;
  }
  function wkbHasZ(t) {
    var n = Number(t);
    if (n >= 0x80000000) return true;
    return (n >= 1000 && n < 2000) || n >= 3000;
  }
  function wkbHasM(t) {
    var n = Number(t);
    if (n >= 0x80000000) return false;
    return n >= 2000;
  }
  // その形のレイヤか(point: 1/4, line: 2/5, polygon: 3/6)
  function wkbMatches(m, t) {
    var b = wkbBase(t);
    if (m === "point") return b === 1 || b === 4;
    if (m === "line") return b === 2 || b === 5;
    if (m === "polygon") return b === 3 || b === 6;
    return false;
  }

  function coordText(x, y, t) {
    var s = x + " " + y;
    if (wkbHasZ(t)) s += " 0";
    if (wkbHasM(t)) s += " 0";
    return s;
  }
  function wkbTag(t) {
    var z = wkbHasZ(t), m = wkbHasM(t);
    if (z && m) return " ZM";
    if (z) return " Z";
    if (m) return " M";
    return "";
  }

  // 1点の WKT。Multi のレイヤには MULTIPOINT、Z/M 付きには 0 を補う。
  function buildPointWkt(x, y, t) {
    var c = coordText(x, y, t);
    return wkbBase(t) === 4 ? ("MULTIPOINT" + wkbTag(t) + " ((" + c + "))")
                            : ("POINT" + wkbTag(t) + " (" + c + ")");
  }

  // 線の WKT。Multi のレイヤには MULTILINESTRING、Z/M 付きには 0 を補う。
  // (Z/M やMultiが合わないと addFeature が成功を返しても入らない例があったため)
  function buildLineWkt(verts, t) {
    var parts = [];
    for (var i = 0; i < verts.length; i++) parts.push(coordText(verts[i].x, verts[i].y, t));
    var body = "(" + parts.join(", ") + ")";
    return wkbBase(t) === 5 ? ("MULTILINESTRING" + wkbTag(t) + " (" + body + ")")
                            : ("LINESTRING" + wkbTag(t) + " " + body);
  }

  // ポリゴンの WKT。始点を末尾に足して閉じる。Multi のレイヤには MULTIPOLYGON。
  function buildPolygonWkt(verts, t) {
    var parts = [];
    for (var i = 0; i < verts.length; i++) parts.push(coordText(verts[i].x, verts[i].y, t));
    parts.push(coordText(verts[0].x, verts[0].y, t));
    var ring = "((" + parts.join(", ") + "))";
    return wkbBase(t) === 6 ? ("MULTIPOLYGON" + wkbTag(t) + " (" + ring + ")")
                            : ("POLYGON" + wkbTag(t) + " " + ring);
  }

  // ---- 自己交差の判定 ----
  // 頂点 [{x,y}] を始点と終点を結んで閉じた輪とみなし、隣り合わない辺どうしが
  // 交わる(接する・重なるも含む)なら true。始点と終点を結ぶ辺も調べる。
  function segOrient(ax, ay, bx, by, cx, cy) {
    var v = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
    return v > 0 ? 1 : (v < 0 ? -1 : 0);
  }
  function onSegment(ax, ay, bx, by, cx, cy) {
    return Math.min(ax, bx) <= cx && cx <= Math.max(ax, bx) &&
           Math.min(ay, by) <= cy && cy <= Math.max(ay, by);
  }
  function segmentsIntersect(p1, p2, p3, p4) {
    var d1 = segOrient(p3.x, p3.y, p4.x, p4.y, p1.x, p1.y);
    var d2 = segOrient(p3.x, p3.y, p4.x, p4.y, p2.x, p2.y);
    var d3 = segOrient(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    var d4 = segOrient(p1.x, p1.y, p2.x, p2.y, p4.x, p4.y);
    if (d1 !== d2 && d3 !== d4 && d1 !== 0 && d2 !== 0 && d3 !== 0 && d4 !== 0) return true;
    if (d1 === 0 && onSegment(p3.x, p3.y, p4.x, p4.y, p1.x, p1.y)) return true;
    if (d2 === 0 && onSegment(p3.x, p3.y, p4.x, p4.y, p2.x, p2.y)) return true;
    if (d3 === 0 && onSegment(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y)) return true;
    if (d4 === 0 && onSegment(p1.x, p1.y, p2.x, p2.y, p4.x, p4.y)) return true;
    return false;
  }
  // 戻り値: 交わる辺の番号 [i, j](無ければ null)
  function findSelfIntersection(verts) {
    var n = verts.length;
    if (n < 4) return null;
    for (var i = 0; i < n; i++) {
      var a1 = verts[i], a2 = verts[(i + 1) % n];
      for (var j = i + 2; j < n; j++) {
        if (i === 0 && j === n - 1) continue;   // 始点を共有する隣の辺
        var b1 = verts[j], b2 = verts[(j + 1) % n];
        if (segmentsIntersect(a1, a2, b1, b2)) return [i, j];
      }
    }
    return null;
  }

  // ---- レイヤ ----
  function layerByName(name) {
    if (!name) return null;
    try {
      var ls = qgisProject.mapLayersByName(name);
      if (ls && ls.length > 0) return ls[0];
    } catch (e) { log("mapLayersByName exception: " + e); }
    return null;
  }

  // ---- レイヤ一覧(非表示のレイヤも含む) ----
  // qgisProject.mapLayers() は QField では関数として使えず、mapSettings.layers は表示中のレイヤだけなので、
  // QField の凡例のモデル(dashBoard.layerTree)から集める。読めなければ表示中のレイヤだけを使う。
  // 戻り値: [{ name, layer, row }]
  property bool sourceLogged: false
  property string layerSource: ""   // どの方法でレイヤ一覧を取れたか(ログ用)

  // ベクタレイヤか(wkbType が呼べるか)
  function asVector(v) {
    try { if (v && typeof v.wkbType === "function") { v.wkbType(); return v; } } catch (e) {}
    return null;
  }

  // 方法1: ProjectUtils.mapLayers(qgisProject)(プロジェクトの全レイヤ。非表示も含む。実機で確認済み)
  // (qgisProject.mapLayers() と qgisProject.layerTreeRoot() は QField では関数として使えなかった。
  //  凡例のモデルは折りたたまれたグループの中のレイヤを含まない)
  function layersFromProjectUtils() {
    var out = [];
    var m = ProjectUtils.mapLayers(qgisProject);
    for (var id in m) { var l = asVector(m[id]); if (l) out.push(l); }
    return out;
  }

  // 方法2: 地図に表示中のレイヤだけ
  function layersFromMapSettings() {
    var out = [];
    var ls = mapCanvas.mapSettings.layers;
    for (var i = 0; i < ls.length; i++) { var l = asVector(ls[i]); if (l) out.push(l); }
    return out;
  }

  // 戻り値: [{ name, layer }](表示中のレイヤを先に名前順、続いて非表示のレイヤを名前順。重複なし)
  function allVectorLayers() {
    var tries = [
      ["ProjectUtils.mapLayers", layersFromProjectUtils],
      ["mapSettings.layers", layersFromMapSettings]
    ];
    var ls = [];
    for (var t = 0; t < tries.length; t++) {
      try {
        ls = tries[t][1]();
        if (ls.length > 0) { layerSource = tries[t][0]; break; }
      } catch (e) {
        if (!sourceLogged) log("Layer list " + tries[t][0] + " failed: " + e);
      }
    }
    sourceLogged = true;
    var out = [], seen = {};
    for (var i = 0; i < ls.length; i++) {
      var nm = String(ls[i].name);
      if (!seen[nm]) { seen[nm] = true; out.push({ name: nm, layer: ls[i] }); }
    }
    for (var k = 0; k < out.length; k++) out[k].visible = isLayerVisible(out[k].layer);
    out.sort(function(a, b) {
      if (a.visible !== b.visible) return a.visible ? -1 : 1;
      return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0);
    });
    return out;
  }

  // 出力先にできるマークアップ。コレクションごとに「@markup:uuid」(v1.39)。無ければ新しく作る用の「@markup」。
  // QField 4.4 より前は空
  function markupNames() {
    var names = [];
    if (!markupAvailable()) return names;
    var cs = [];
    try { cs = markupManager.collections; } catch (e2) { log("markupManager.collections exception: " + e2); }
    for (var j = 0; j < cs.length; j++) { try { names.push(markupKey + ":" + cs[j].uuid); } catch (e3) {} }
    if (cs.length === 0) names.push(markupKey);
    return names;
  }

  // ---- マークアップ(QField 4.4、v1.36 デバッグ版) ----
  // 出力先の設定に「マークアップ」を足す。値は markupKey(レイヤ名と重ならない文字)。
  // QField のソース(4.4.1)で確認: context property markupManager、dashBoard.activeCollection、
  // collection.addItem(collection.createItem(label, description, geometry, color))。形は WGS84。
  // QField の QfMarkupToolbar も同じ方法で追加している(v1.36 デバッグ版で実機確認)。
  readonly property string markupKey: "@markup"
  // 色の一覧(v1.38)。種別ボタンと同じく画面左に並べ、選んだ色で描く。選んだ色は typeValue に覚える。
  // QField のマークアップの色(QfProjectUtils.colorPresets、v1.37 の実機ログで ColorBrewer Set1 の 5 色)を先に、
  // 残りを Set1 の残りと黒で埋めて 10 色にする。
  readonly property var markupBaseColors: ["#e41a1c", "#377eb8", "#4daf4a", "#984ea3", "#ff7f00",
                                           "#ffff33", "#a65628", "#f781bf", "#999999", "#000000"]
  function markupColorItems() {
    var out = [];
    function add(c) {
      c = String(c).toLowerCase();
      if (out.length >= 10 || !/^#[0-9a-f]{6}([0-9a-f]{2})?$/.test(c)) return;
      for (var k = 0; k < out.length; k++) if (out[k].value === c) return;
      out.push({ label: c, value: c, icon: "", swatch: c });
    }
    try {
      var ps = QfProjectUtils.colorPresets(qgisProject);
      for (var i = 0; i < ps.length; i++) add(ps[i]);
    } catch (e) { log("colorPresets exception: " + e); }
    for (var j = 0; j < markupBaseColors.length; j++) add(markupBaseColors[j]);
    return out;
  }
  function isMarkup(name) { return name === markupKey || String(name).indexOf(markupKey + ":") === 0; }
  function markupUuidOf(name) { return String(name).indexOf(markupKey + ":") === 0 ? String(name).substring(markupKey.length + 1) : ""; }
  // markupManager.collection(uuid) は使わない(v1.39.1)。コレクションには QObject の親が無いため、
  // Q_INVOKABLE の戻り値として受け取ると JS 側の持ち物になり、GC で消されて QField が落ちる(v1.39 の実機)。
  // プロパティ markupManager.collections から探す(プロパティで読んだものは JS の持ち物にならない)。
  function markupByUuid(uuid) {
    if (!uuid) return null;
    try {
      var cs = markupManager.collections;
      for (var i = 0; i < cs.length; i++) if (cs[i].uuid === uuid) return cs[i];
    } catch (e) { log("markupManager.collections exception: " + e); }
    return null;
  }
  function markupAvailable() {
    try { return typeof markupManager !== "undefined" && markupManager !== null; } catch (e) { return false; }
  }
  // 今のコレクション。無ければ最初のもの。create なら「Pen Sketch」を作る。
  // name が「@markup:uuid」ならそのコレクション(消えていれば null)。「@markup」なら以下の順(v1.36 の動き)。
  function markupCollection(create, name) {
    var uid = markupUuidOf(name || "");
    if (uid) {
      var cu = markupByUuid(uid);
      log("Markup collection: " + (cu ? safe(function() { return cu.name; }) + " (chosen, count=" + safe(function() { return cu.count; }) + ")" : "not found " + uid));
      return cu;
    }
    var col = null, how = "";
    var db = null;
    try { db = iface.findItemByObjectName("dashBoard"); } catch (e) {}
    try { if (db && db.activeCollection) { col = db.activeCollection; how = "active"; } } catch (e1) { log("activeCollection exception: " + e1); }
    if (!col) {
      try {
        var cs = markupManager.collections;
        if (cs && cs.length > 0) { col = cs[0]; how = "first"; }
      } catch (e2) { log("markupManager.collections exception: " + e2); }
    }
    if (!col && create) {
      try {
        var uuid = markupManager.createCollection("Pen Sketch");
        col = markupByUuid(uuid);
        how = "created " + uuid;
        try { if (db && col) db.activeCollection = col; } catch (e3) { log("Setting activeCollection failed: " + e3); }
      } catch (e4) { log("createCollection exception: " + e4); }
    }
    log("Markup collection: " + (col ? safe(function() { return col.name; }) + " (" + how + ", count=" + safe(function() { return col.count; }) + ")" : "none") +
        " / collections=" + safe(function() { return markupManager.collectionNames.join("|"); }));
    return col;
  }
  // verts: プロジェクトCRSの点 [{x,y,pt}]。kind: point / line / polygon。保存できたら true
  function saveMarkup(kind, verts) {
    if (qfEditMode) {
      toast(tl("QField が編集モードのため追加しません。閲覧モードにしてください", "Not added: QField is in edit mode. Switch to browse mode"));
      log("Edit mode: not adding");
      return false;
    }
    var col = markupCollection(true, cfg[mode].layer);
    if (!col) { toast(tl("マークアップのコレクションが見つかりません(帯の右端の設定を確認)", "Markup collection not found (check the layer settings)")); return false; }
    try {
      var pc = mapCanvas.mapSettings.destinationCrs;
      var wgs = CoordinateReferenceSystemUtils.wgs84Crs();
      var out = [];
      for (var i = 0; i < verts.length; i++) {
        var q = GeometryUtils.reprojectPoint(verts[i].pt, pc, wgs);
        out.push({ x: q.x, y: q.y });
      }
      var wkt = kind === "point" ? buildPointWkt(out[0].x, out[0].y, 1)
              : kind === "polygon" ? buildPolygonWkt(out, 3) : buildLineWkt(out, 2);
      log("Markup save: " + kind + " " + pc.authid + " -> " + safe(function() { return wgs.authid; }) + " " + wkt.substring(0, 80));
      var geom = GeometryUtils.createGeometryFromWkt(wkt);
      var color = (selectedIndex >= 0 && selectedIndex < typeItems.length && typeItems[selectedIndex].swatch) ? typeItems[selectedIndex].swatch : markupBaseColors[0];
      log("Markup color: " + color);
      var item = col.createItem("", "", geom, color);
      // addItem はコレクションの仮のレイヤを作り直す(古いレイヤは消える)。地物の一覧がそのレイヤの地物を
      // 持ったままだと、消えたレイヤを指して QField が落ちるおそれがある(vt のあとに描いて落ちた実機の流れから推定。閉じるようにして落ちなくなった、v1.42)。
      // 一覧が開いていれば先に閉じる。
      try {
        var ffm = featureFormAndModel();
        if (ffm.ff && String(ffm.ff.state) !== "Hidden") resetFeatureForm(ffm, "before adding a markup");
      } catch (eff) { log("Closing list before markup failed: " + eff); }
      var uuid = col.addItem(item);
      log("addItem uuid=" + uuid + " count=" + safe(function() { return col.count; }));
      if (!uuid) { toast(tl("マークアップに保存できませんでした", "Failed to save the markup")); return false; }
      return true;
    } catch (e) {
      log("Markup save exception: " + e);
      toast(tl("保存でエラーが起きました", "An error occurred while saving"));
    }
    return false;
  }

  // 地図に表示中か
  function isLayerVisible(layer) {
    try {
      var ls = mapCanvas.mapSettings.layers;
      for (var i = 0; i < ls.length; i++) if (ls[i] === layer || String(ls[i].name) === String(layer.name)) return true;
    } catch (e) {}
    return false;
  }

  // ---- 設定の記憶(プロジェクトごと) ----
  // QtCore の Settings は実機で再起動後も値が残ることを確認済み(Pen Auto Split v0.4)。
  // import できない環境でプラグイン全体が読めなくなるのを避けるため createQmlObject で作る。
  property var store: null
  property string loadedProject: "\u0000"

  function initStore() {
    try {
      store = Qt.createQmlObject("import QtQuick\nimport QtCore\nSettings { category: \"PenSketch\" }", plugin, "store");
    } catch (e) { log("Settings storage unavailable: " + e); store = null; }
  }

  function projectKey() {
    var f = "";
    try { f = String(qgisProject.fileName || ""); } catch (e) {}
    // パスをそのままキーにすると区切り記号が入るので、短いハッシュにする
    return "p" + hashText(f);
  }
  function hashText(f) {
    var h = 0;
    for (var i = 0; i < f.length; i++) h = ((h * 31) + f.charCodeAt(i)) | 0;
    return (h >>> 0).toString(16);
  }

  function storeGet(m, k, def) {
    if (!store) return def;
    try {
      var v = store.value(projectKey() + "_" + m + "_" + k, def);
      return (v === undefined || v === null) ? def : String(v);
    } catch (e) { return def; }
  }

  function storeSet(m, k, v) {
    if (!store) return;
    try { store.setValue(projectKey() + "_" + m + "_" + k, v); } catch (e) { log("setValue failed: " + e); }
  }

  // 端末ごと(プロジェクトによらない)の値
  function storeGetGlobal(k, def) {
    if (!store) return def;
    try { var v = store.value("global_" + k, def); return (v === undefined || v === null) ? def : String(v); }
    catch (e) { return def; }
  }
  function storeSetGlobal(k, v) {
    if (!store) return;
    try { store.setValue("global_" + k, v); store.sync(); } catch (e) { log("setValue failed: " + e); }
  }
  function loadGlobal() {
    // v1.7 から「ペンを使用する」のチェック(キー usePen)。以前の inputMode は引き継がず、
    // 更新後は未設定として初回の設定画面をもう一度出す(#14)
    var up = storeGetGlobal("usePen", "");
    inputModeSet = up === "true" || up === "false";
    // v1.46 から symbolStyle。以前のチェック(showSymbols)がオンなら「絵だけ」として引き継ぐ
    var st = storeGetGlobal("symbolStyle", "");
    if (st !== "text" && st !== "both" && st !== "icon") st = storeGetGlobal("showSymbols", "false") === "true" ? "icon" : "text";
    symbolStyle = st;
    inputMode = up === "true" ? "pen" : "finger";
    log("Common settings: input=" + (inputModeSet ? inputModeName(inputMode) : "not set") + "" +
        " -> finger drawing=" + (fingerAllowed ? "yes" : "no"));
  }
  // 初回の設定画面を出す(設定が済むと、そのままオンになる)
  function openFirstRun() {
    commonDialog.firstRun = true;
    commonDialog.open();
  }

  // ---- レイヤごとの種別の設定(#34、v1.48) ----
  // 覚える値: "hide"(一覧に出さない) / "none"(種別なし) / "field:フィールド名"。覚えていなければ "" 。
  // 種別は、値マップ付きの TYPE フィールドがあればそれ、無ければ「隠す」が初期値
  function layerKey(name) { return "layer_" + hashText(String(name)); }
  function savedLayerSetting(name) { return storeGet(layerKey(name), "set", ""); }
  function saveLayerSetting(name, v) {
    storeSet(layerKey(name), "set", v);
    try { store.sync(); } catch (e) {}
    log("Layer setting: " + name + " = " + v);
  }
  // 値マップ付きの TYPE フィールド(大文字小文字は区別しない)。無ければ ""。
  // 調べるのに時間がかかるので、見つかったものだけレイヤの id で覚えておく
  property var typeFieldCache: ({})
  function typeFieldOf(layer) {
    if (!layer) return "";
    var id = safe(function() { return layer.id; });
    if (typeFieldCache[id]) return typeFieldCache[id];
    var names = fieldNames(layer).filter(function(n) { return n.toUpperCase() === "TYPE"; });
    if (names.length === 0) return "";
    var maps = scanValueMaps(layer);
    for (var i = 0; i < names.length; i++) if (maps[names[i]]) { typeFieldCache[id] = names[i]; return names[i]; }
    return "";
  }
  // そのレイヤの種別の設定(覚えた値、無ければ初期値)。マークアップは色を選ぶので "none"
  function layerSetting(name) {
    if (isMarkup(name)) return "none";
    var st = savedLayerSetting(name);
    if (st !== "") return st;
    var f = typeFieldOf(layerByName(name));
    return f !== "" ? "field:" + f : "hide";
  }

  // レイヤの形。point / line / polygon。どれでもなければ ""
  function kindOf(layer) {
    var ks = ["point", "line", "polygon"];
    try { var t = layer.wkbType(); for (var i = 0; i < ks.length; i++) if (wkbMatches(ks[i], t)) return ks[i]; } catch (e) {}
    return "";
  }
  // レイヤの一覧の元。[{ kind, name, label, markup }]。マークアップは1つのコレクションに3種類とも描けるので3行にする。
  // withHidden: 「隠す」のレイヤも入れる(レイヤの設定用)
  function layerEntries(withHidden) {
    var out = [], ks = ["point", "line", "polygon"];
    var mks = markupNames();
    for (var i = 0; i < mks.length; i++)
      for (var k = 0; k < ks.length; k++) out.push({ kind: ks[k], name: mks[i], label: entryLabel(ks[k], mks[i]), markup: true });
    var all = allVectorLayers();
    for (var j = 0; j < all.length; j++) {
      var kd = kindOf(all[j].layer);
      if (kd === "" || (!withHidden && layerSetting(all[j].name) === "hide")) continue;
      out.push({ kind: kd, name: all[j].name, label: entryLabel(kd, all[j].name), markup: false });
    }
    return out;
  }
  function entryLabel(kind, name) {
    if (isMarkup(name)) {
      var mc = markupByUuid(markupUuidOf(name));
      return (mc ? mc.name : tl("新しいコレクション", "New collection")) + tl("(", " (") + modeLabel(kind) + tl(")", ")");
    }
    var l = layerByName(name);
    return name + (l && !isLayerVisible(l) ? tl("(非表示)", " (hidden)") : "");
  }

  // レイヤを出力先にする。そのレイヤの種別の設定と、最後に選んだ種別を読み込む
  function chooseLayer(kind, name) {
    var c = cfg[kind], st = layerSetting(name);
    c.layer = name;
    c.field = st.indexOf("field:") === 0 ? st.substring(6) : "";
    c.typeValue = storeGet(layerKey(name), "type", "");
    lastDrawMode = kind;
    saveCfg(kind);
    log("Layer chosen: " + modeName(kind) + " " + name + " (" + st + ")");
  }

  // 帯の表示を今の状態に合わせる。範囲選択で別のレイヤを対象にしているときは、そのレイヤを出す
  function refreshBar() {
    var k = lastDrawMode, n = cfg[lastDrawMode].layer;
    if (mode === "select" && cfg.select.target === "layer") { n = cfg.select.layer; k = kindOf(layerByName(n)) || k; }
    if (n !== "" && !isMarkup(n) && !layerByName(n)) n = "";
    if (markupUuidOf(n) !== "" && !markupByUuid(markupUuidOf(n))) n = "";
    barKind = k;
    barName = n;
    // マークアップは形を絵で示すので、幅の狭い帯では名前だけにする
    var mc = isMarkup(n) ? markupByUuid(markupUuidOf(n)) : null;
    barLabel = n === "" ? tl("レイヤを選ぶ", "Choose a layer") : mc ? mc.name : entryLabel(k, n);
  }

  // ツールバーのボタンのタップ: オン・オフ
  property double lastPowerTap: 0
  function powerTap() {
    // 1回のペンのタップが2回届いても、オンにしてすぐオフにしないようにする
    var now = Date.now();
    if (now - lastPowerTap < 300) { log("Button tapped twice within 300ms, ignored"); return; }
    lastPowerTap = now;
    refreshLanguage();
    if (!inputModeSet) { openFirstRun(); return; }
    if (drawingVertices) { toast(tl("描いている途中です。先に確定か破棄をしてください", "Confirm or discard the shape first")); return; }
    if (barOn) powerOff("button"); else powerOn();
  }
  function powerOn() {
    if (qfEditMode) { toast(tl("編集モードでは使用できません", "Not available in edit mode")); return; }
    ensureLoaded();
    findQfItems();
    closeVertexTuner();
    vtPanelOpen = false;
    barOn = true;
    log("Pen Sketch on");
    refreshBar();
    if (barName !== "") toggleMode(lastDrawMode);
    else openLayerList();
  }
  function powerOff(why) {
    log("Pen Sketch off (" + why + ")");
    layerPopup.close();
    barOn = false;
    mode = "";
    clearVertices();
    syncPalette();
  }

  // レイヤの一覧を開く(帯のレイヤ名のタップ)
  function openLayerList() {
    ensureLoaded();
    layerPopup.entries = layerEntries(false);
    log("Layer list: " + layerPopup.entries.length + " entries");
    layerPopup.open();
  }
  // 帯のレイヤ名のタップ: 開いていれば閉じる(v1.49)。閉じたのと同じタップが帯にも届いたときは、開き直さない
  property double layerListClosedAt: 0
  function layerTap() {
    if (layerPopup.visible) { layerPopup.close(); return; }
    if (Date.now() - layerListClosedAt < 300) { log("Layer name tapped right after closing the list, ignored"); return; }
    openLayerList();
  }
  // 一覧で選んだとき。範囲選択中なら、そのレイヤを対象にして範囲選択を続ける。それ以外は描く
  function pickLayer(e) {
    if (!layerPopup.opened) return;   // 1回のタップが2回届くことがあった(v1.48 の実機ログ)。閉じ始めたら受けない
    layerPopup.close();
    var sel = mode === "select";
    chooseLayer(e.kind, e.name);
    if (sel) {
      cfg.select.target = "output";
      saveCfg("select");
      syncPalette();
    } else {
      mode = "";
      toggleMode(e.kind);
    }
  }
  // プロジェクトを開き直したら、レイヤが入れ替わるのでオフにする
  Connections {
    target: iface
    ignoreUnknownSignals: true
    function onLoadProjectTriggered() { plugin.typeFieldCache = {}; if (plugin.barOn) plugin.powerOff("project change"); }
    function onLoadProjectEnded() { plugin.typeFieldCache = {}; }
  }

  function saveCfg(m) {
    if (!store) return;
    if (m === "select") {
      storeSet("select", "target", cfg.select.target);
      storeSet("select", "layer", cfg.select.layer);
    } else {
      storeSet(m, "layer", cfg[m].layer);
      storeSet(m, "field", cfg[m].field);
      storeSet(m, "type", cfg[m].typeValue);
      if (m !== "point") storeSet(m, "draw", cfg[m].draw);
      if (cfg[m].layer !== "") storeSet(layerKey(cfg[m].layer), "type", cfg[m].typeValue);
      storeSet("bar", "kind", lastDrawMode);
    }
    try { store.sync(); } catch (e) {}
  }

  // 開いているプロジェクトが変わっていたら、そのプロジェクトの設定を読み込む。
  function ensureLoaded() {
    var pk = projectKey();
    if (pk === loadedProject) return;
    loadedProject = pk;
    var ms = ["point", "line", "polygon"];
    for (var i = 0; i < ms.length; i++) {
      var c = cfg[ms[i]];
      c.layer = storeGet(ms[i], "layer", "");
      c.field = storeGet(ms[i], "field", "");
      c.typeValue = storeGet(ms[i], "type", "");
      if (ms[i] !== "point") c.draw = storeGet(ms[i], "draw", "free") === "vertex" ? "vertex" : "free";
      c.items = [];
      c.sel = -1;
      // v1.47 までの、形ごとの設定を引き継ぐ(TYPE の無いレイヤも「隠す」にしない)
      if (c.layer !== "" && !isMarkup(c.layer) && savedLayerSetting(c.layer) === "") {
        saveLayerSetting(c.layer, c.field === "" ? "none" : "field:" + c.field);
        storeSet(layerKey(c.layer), "type", c.typeValue);
      }
    }
    // 最後に使ったレイヤの形。覚えていなければ、出力先のある最初の形
    var bk = storeGet("bar", "kind", "");
    if (ms.indexOf(bk) < 0) {
      bk = "point";
      for (var b = 0; b < ms.length; b++) if (cfg[ms[b]].layer !== "") { bk = ms[b]; break; }
    }
    lastDrawMode = bk;
    cfg.select.target = storeGet("select", "target", "output");
    cfg.select.layer = storeGet("select", "layer", "");
    log("Settings loaded (" + pk + "): point=" + (cfg.point.layer || "not selected") + "/" + (cfg.point.field || "no type") +
        " line=" + (cfg.line.layer || "not selected") + "/" + (cfg.line.field || "no type") + "/" + cfg.line.draw +
        " polygon=" + (cfg.polygon.layer || "not selected") + "/" + (cfg.polygon.field || "no type") + "/" + cfg.polygon.draw +
        " select=" + cfg.select.target + "/" + (cfg.select.layer || "-"));
  }

  function fieldNames(layer) {
    try {
      var n = layer.fields.names;
      var arr = [];
      for (var k = 0; k < n.length; k++) arr.push(String(n[k]));
      return arr;
    } catch (e) { log("layer.fields.names failed: " + e); }
    return [];
  }

  // ---- 値マップの読み取り ----
  // 値マップの設定 map は、[{説明: 値}, ...] の配列か {説明: 値} の形。
  // QGIS の NULL を表す特別な値は除く。
  function parseValueMap(map) {
    var items = [];
    var NULLV = "{2839923C-8B7D-419E-B84B-CA2FE9B80EC7}";
    function addPair(desc, val) {
      if (String(val) === NULLV) return;
      items.push({ label: String(desc), value: String(val) });
    }
    if (map === undefined || map === null) return items;
    if (map.length !== undefined && typeof map !== "string") {
      for (var i = 0; i < map.length; i++) {
        var e = map[i];
        for (var k in e) addPair(k, e[k]);
      }
    } else {
      for (var k2 in map) addPair(k2, map[k2]);
    }
    return items;
  }

  // QField の属性フォーム用モデル(AttributeFormModel)から、値マップのあるフィールドを集める。
  // (layer.editorWidgetSetup は QField では関数として使えず、editFormConfig も空だったため)
  // 役割(role)の番号は版で変わるかもしれないので決め打ちにせず、
  // 各項目の値のうち「フィールド名」「"ValueMap"」「map を持つ設定」を探して判定する。
  // 戻り値: { フィールド名: [種別...], ... }
  property var formModelObj: null

  function scanValueMaps(layer) {
    var result = {};
    if (!layer) return result;
    var names = fieldNames(layer);
    var am = formModelObj;
    if (!am) {
      try {
        am = Qt.createQmlObject("import QtQuick\nimport org.qfield\nAttributeFormModel { featureModel: FeatureModel {} }", plugin, "formModel");
        formModelObj = am;
      } catch (e) { log("AttributeFormModel creation failed: " + e); return result; }
    }
    try {
      if (am.featureModel.currentLayer !== layer) am.featureModel.currentLayer = layer;
    } catch (e1) { log("Cannot set currentLayer on FeatureModel: " + e1); return result; }

    var visited = 0;
    function walk(parentIdx, depth) {
      var n = 0;
      try { n = parentIdx ? am.rowCount(parentIdx) : am.rowCount(); } catch (e2) { return; }
      for (var r = 0; r < n && visited < 300; r++) {
        var idx = null;
        try { idx = parentIdx ? am.index(r, 0, parentIdx) : am.index(r, 0); } catch (e3) { continue; }
        visited++;
        var fname = null, isValueMap = false, cfgItems = [];
        for (var role = 256; role <= 330; role++) {
          var v;
          try { v = am.data(idx, role); } catch (e4) { continue; }
          if (v === undefined || v === null || v === "") continue;
          if (typeof v === "string") {
            if (v === "ValueMap") isValueMap = true;
            else if (fname === null && names.indexOf(v) >= 0) fname = v;
          } else if (typeof v === "object" && cfgItems.length === 0) {
            try { if (v.map !== undefined) cfgItems = parseValueMap(v.map); } catch (e5) {}
          }
        }
        if (fname !== null && isValueMap && cfgItems.length > 0 && result[fname] === undefined) {
          result[fname] = cfgItems;
        }
        if (depth < 4) walk(idx, depth + 1);
      }
    }
    walk(null, 0);
    var found = [];
    for (var f in result) found.push(f + "(" + result[f].length + ")");
    log("Value-map fields (" + safeName(layer) + "): " + (found.length ? found.join(", ") : "none") + " / checked=" + visited);
    return result;
  }

  function safeName(layer) {
    try { return layer ? layer.name : "none"; } catch (e) { return "?"; }
  }

  // ---- モードの切り替え ----
  // 種別ボタンの表示を、今のモードの設定に合わせる。
  function syncPalette() {
    var c = mode !== "" ? cfg[mode] : null;
    typeItems = c ? c.items : [];
    selectedIndex = c ? c.sel : -1;
    var mk = !!(c && mode !== "select" && isMarkup(c.layer));
    showPalette = !!(c && mode !== "select" && (c.field !== "" || mk));
    var all = typeItems.length > 0;
    for (var i = 0; i < typeItems.length; i++) if (!typeItems[i].icon) { all = false; break; }
    var any = false;
    for (var j = 0; j < typeItems.length; j++) if (typeItems[j].icon) { any = true; break; }
    iconOnly = (symbolStyle === "icon" && all) || mk;   // マークアップの色は色の丸だけ(v1.38)
    iconAndText = !iconOnly && showSymbols && any;
    var vm = (mode === "line" || mode === "polygon") && cfg[mode].draw === "vertex";
    if (vm !== vertexMode) { vertexMode = vm; if (!vm) clearVertices(); }
    refreshBar();
  }

  // ---- 種別のシンボルの絵(#6) ----
  // QField の凡例のモデル(dashBoard.layerTree)で、レイヤの行の下にあるシンボルの行から
  // 画像(role 260 付近の "image://legend/...")と条件式(role 282 付近の "TYPE" = '値')を読む。
  // role の番号は決め打ちにせず、値の形(image:// で始まる文字列、= を含む式)で探す。
  // 戻り値: { 値: 画像URL }。凡例でレイヤが折りたたまれているとシンボルの行が無く、空になる。
  function legendModel() {
    try { var db = iface.findItemByObjectName("dashBoard"); return db ? db.layerTree : null; }
    catch (e) { return null; }
  }

  // 条件式から、そのフィールドの値を取り出す("F" = 'v' / F = 'v' / "F" IN ('a','b'))
  function valuesFromExpr(expr, field) {
    var out = [];
    if (!expr) return out;
    var f = field.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    var re1 = new RegExp('"?' + f + '"?\\s*=\\s*\'((?:[^\']|\'\')*)\'', "i");
    var m1 = re1.exec(expr);
    if (m1) out.push(m1[1].replace(/''/g, "'"));
    var re2 = new RegExp('"?' + f + '"?\\s+IN\\s*\\(([^)]*)\\)', "i");
    var m2 = re2.exec(expr);
    if (m2) {
      var re3 = /'((?:[^']|'')*)'/g, m3;
      while ((m3 = re3.exec(m2[1])) !== null) out.push(m3[1].replace(/''/g, "'"));
    }
    return out;
  }

  function legendSymbols(layer, field, items) {
    var result = {};
    var tm = legendModel();
    if (!tm || !layer) { log("Symbols: legend model not available"); return result; }
    var n = 0;
    try { n = tm.rowCount(); } catch (e) { return result; }
    var layerRow = -1, layerLevel = 0, lvlRole = 271;
    try { if (FlatLayerTreeModel.TreeLevel !== undefined) lvlRole = FlatLayerTreeModel.TreeLevel; } catch (e0) {}
    for (var r = 0; r < n && layerRow < 0; r++) {
      var idx = tm.index(r, 0);
      for (var role = 257; role <= 258; role++) {
        try {
          var v = tm.data(idx, role);
          if (v && (v === layer || (v.id !== undefined && v.id === layer.id))) { layerRow = r; break; }
        } catch (e1) {}
      }
    }
    if (layerRow < 0) { log("Symbols: no legend row for layer " + layer.name + " (group collapsed?)"); return result; }
    try { layerLevel = Number(tm.data(tm.index(layerRow, 0), lvlRole)); } catch (e2) {}
    var labels = {};
    for (var k = 0; k < items.length; k++) { labels[items[k].label] = items[k].value; labels[items[k].value] = items[k].value; }
    var found = 0, rows = 0;
    for (var r2 = layerRow + 1; r2 < n; r2++) {
      var idx2 = tm.index(r2, 0);
      var lv = layerLevel + 1;
      try { lv = Number(tm.data(idx2, lvlRole)); } catch (e3) {}
      if (lv <= layerLevel) break;   // 次のレイヤやグループ
      rows++;
      var img = "", exprs = [], name = "";
      for (var role2 = 256; role2 <= 300; role2++) {
        var v2;
        try { v2 = tm.data(idx2, role2); } catch (e4) { continue; }
        if (typeof v2 !== "string" || v2 === "") continue;
        if (v2.indexOf("image://") === 0) img = v2;
        else if (v2.indexOf("=") >= 0 || /\sIN\s*\(/i.test(v2)) exprs.push(v2);
        else if (role2 === 262) name = v2;
      }
      var vals = [];
      for (var q = 0; q < exprs.length; q++) vals = vals.concat(valuesFromExpr(exprs[q], field));
      // 式で見つからなければ、凡例の名前が値マップの説明か値と同じなら使う
      if (vals.length === 0 && name !== "" && labels[name] !== undefined) vals.push(labels[name]);
      if (rows <= 10) log("Symbol row " + r2 + ": name=" + name + " expr=" + exprs.join(" / ").substring(0, 80) + " image=" + (img ? "yes" : "none") + " -> values=" + vals.join(","));
      if (img) for (var w = 0; w < vals.length; w++) if (result[vals[w]] === undefined) { result[vals[w]] = img; found++; }
    }
    log("Symbols: " + layer.name + " legend rows " + rows + ", images matched to values " + found + "" +
        (rows === 0 ? " (cannot read when the layer is collapsed in the legend)" : ""));
    return result;
  }

  // その形の種別一覧を読み直す(field が "" なら種別なし)。
  function reloadTypes(m) {
    var c = cfg[m];
    c.items = [];
    c.sel = -1;
    if (isMarkup(c.layer)) {
      // マークアップは色を選ぶ(v1.38)
      c.items = markupColorItems();
      c.sel = 0;
      for (var mi = 0; mi < c.items.length; mi++) if (c.items[mi].value === c.typeValue) { c.sel = mi; break; }
    } else if (c.field !== "") {
      var maps = scanValueMaps(layerByName(c.layer));
      c.items = maps[c.field] || [];
      c.sel = c.items.length > 0 ? 0 : -1;
      // 種別ボタンに出すシンボルの絵(#6)
      var sym = showSymbols ? legendSymbols(layerByName(c.layer), c.field, c.items) : {};
      for (var j = 0; j < c.items.length; j++) c.items[j].icon = sym[c.items[j].value] || "";
      // 最後に選んだ種別を復元する
      for (var i = 0; i < c.items.length; i++) if (c.items[i].value === c.typeValue) { c.sel = i; break; }
      if (c.items.length === 0) log(modeName(m) + ": field " + c.field + " value map not readable");
    }
    if (m === mode) syncPalette();
  }

  // ほかのプラグイン(Vertex Tuner など)から、Pen Sketch のツールをオフにしてもらう(v1.26)。
  // ツールがオンだと描画用の層(z 1000)がペンの操作を先に取り、Vertex Tuner の「移動」ができないため。
  // QField の選択は消さない。帯は残す(v1.48)。ツールがオンだったかどうかを返す。
  function penSketchToolOff(caller) {
    var who = caller ? String(caller) : "(unknown)";
    if (mode === "") { log(who + " asked to turn the tool off: already off"); return false; }
    var was = mode;
    var dropped = pendingVertices.length;
    mode = "";
    clearVertices();
    syncPalette();
    log(who + " asked to turn the tool off: " + modeName(was) + " off" + (dropped > 0 ? " (discarded " + dropped + " unconfirmed vertices)" : ""));
    if (dropped > 0) toast(tl("Pen Sketch の未確定の線を破棄しました", "Pen Sketch: discarded the unfinished shape"));
    return true;
  }

  // ---- Vertex Tuner との連携(v1.49) ----
  property var vtButton: null         // ツールバーの Vertex Tuner のボタン。無ければ null
  property bool vtPanelOpen: false    // Vertex Tuner のパネルが開いているか(Vertex Tuner v2.21 以降が知らせる)。開いている間は帯を隠す
  function findVertexTuner() {
    var found = null;
    try {
      var kids = menuButton.parent ? menuButton.parent.children : [];
      for (var i = 0; i < kids.length; i++) if (typeof kids[i].vertexTunerPanelClose === "function") { found = kids[i]; break; }
    } catch (e) { log("Looking for Vertex Tuner failed: " + e); }
    vtButton = found;
    return found;
  }
  function openVertexTuner() {
    var b = findVertexTuner();
    if (!b) { log("Vertex Tuner not found"); return; }
    log("Vertex Tuner button in the band");
    b.clicked();
  }
  // Vertex Tuner がパネルを開いたとき・閉じたときに呼ぶ
  function vertexTunerPanelState(open) {
    if (vtPanelOpen === !!open) return;
    vtPanelOpen = !!open;
    log("Vertex Tuner panel " + (vtPanelOpen ? "opened" : "closed"));
  }

  // ペンで帯のボタンを押したときの時刻(v1.49)。ボタンが動いた直後に、同じペンの操作が描画用の層でも終わる
  // (位置は取れず、動いた量は 0)。範囲選択では「触れただけ」と扱って地物の選択を消していた(v1.48 の実機ログ)
  property double penButtonAt: 0
  function markPenButton() { penButtonAt = Date.now(); }

  // ツールをオンにするとき、Vertex Tuner のパネルが開いていれば閉じてもらう(v1.44)。
  // v1.26 で Vertex Tuner が penSketchToolOff を呼ぶのと対になる。関数が無い版の Vertex Tuner なら何もしない
  function closeVertexTuner() {
    var b = findVertexTuner();
    if (!b) return;
    try { if (b.vertexTunerPanelClose("Pen Sketch")) log("Closed the Vertex Tuner panel"); }
    catch (e) { log("Could not close the Vertex Tuner panel: " + e); }
  }

  // 描く(m は point / line / polygon)か範囲選択(select)をオンにする。オンのものをもう一度押すとオフ(帯は残る)。
  // 出力先が未選択なら、レイヤの一覧を開く(v1.48)
  function toggleMode(m) {
    refreshLanguage();
    // 編集モードでは使えない(#16)。ボタンはグレーで、押してもオンにしない
    if (mode !== m && qfEditMode) {
      toast(tl("編集モードでは使用できません", "Not available in edit mode"));
      return;
    }
    if (mode !== m) closeVertexTuner();
    ensureLoaded();
    clearVertices();
    if (mode === m) {
      mode = "";
      syncPalette();
      log(modeName(m) + " off");
      toast(modeLabel(m) + tl(" オフ", " off"));
      return;
    }
    if (m === "select") {
      var sl = selectLayer();
      if (!sl) {
        mode = "";
        syncPalette();
        toast(tl("範囲選択の対象レイヤを選んでください", "Choose a target layer for Select"));
        if (cfg.select.target === "layer") openSettings("select"); else openLayerList();
        return;
      }
      mode = "select";
      syncPalette();
      if (!sl.isMarkupTarget && !isLayerVisible(sl)) toast(tl("注意: 対象レイヤ「" + sl.name + "」は非表示です", "Note: target layer \"" + sl.name + "\" is hidden"));
      log("Select on, target=" + sl.name + " (" + (cfg.select.target === "output" ? "output: " + modeName(lastDrawMode) : "chosen layer") + ")");
      toast(tl("範囲選択 オン → ", "Select on → ") + sl.name);
      return;
    }
    var c = cfg[m];
    // 出力先を確かめる(v1.41: レイヤとマークアップの分かれ道はここだけ)。使えなければ設定を開く
    var markup = isMarkup(c.layer) && markupAvailable();
    var mc = markup ? markupCollection(false, c.layer) : null;
    var layer = markup ? null : layerByName(c.layer);
    var missing = markup ? (!mc && markupUuidOf(c.layer) !== "") : !layer;
    if (missing) {
      mode = "";
      syncPalette();
      toast(markup ? tl("マークアップのコレクションが見つかりません", "Markup collection not found")
                   : tl("出力先のレイヤを選んでください", "Choose an output layer"));
      openLayerList();
      return;
    }
    if (markup) c.field = "";   // マークアップは種別の代わりに色を選ぶ(reloadTypes)
    reloadTypes(m);
    mode = m;
    lastDrawMode = m;
    syncPalette();
    if (markup) {
      log(modeName(m) + " on, output=markup");
      toast(modeLabel(m) + tl(" オン → マークアップ", " on → Markups") + (mc ? " / " + mc.name : ""));
      return;
    }
    log(modeName(m) + " on, output=" + c.layer + " wkbType=" + safeWkb(layer) +
        " type=" + (c.field === "" ? "(no type)" : c.field + " " + c.items.length + ""));
    toast(modeLabel(m) + tl(" オン → ", " on → ") + c.layer +
          (c.field === "" ? "" : " / " + c.field + " " + c.items.length + tl("件", " types")) +
          (isLayerVisible(layer) ? "" : tl("(非表示のレイヤです)", " (hidden layer)")));
  }

  function safeWkb(layer) {
    try { return String(layer.wkbType()); } catch (e) { return "n/a"; }
  }

  function selectType(i) {
    selectedIndex = i;
    if (mode !== "" && mode !== "select") {
      cfg[mode].sel = i;
      if (typeItems[i]) { cfg[mode].typeValue = typeItems[i].value; saveCfg(mode); }
    }
    log("Type chosen: " + (typeItems[i] ? typeItems[i].label : i));
  }

  // ツールがオンのときに、ペンで押した位置にあるプラグインのボタン(v1.16)。
  // QField のボタンはペンの操作を受け取らずに下へ通すので、描画用の層が受け取ってしまう
  // (v1.13〜v1.15 の実機ログ)。containmentMask では外せなかったため、描画用の層で受けたうえで、
  // ボタンの上なら描かずに、そのボタンのタップ(または長押し)として動かす。
  // v1.25: 同じプラグインのツールバーに並ぶ、ほかのプラグインのボタン(Vertex Tuner など)も対象にする。
  // 範囲選択のあとに Vertex Tuner のボタンをペンで押せなかった(ツールがオンのままで、描画用の層が受けていた)。
  function buttonAt(pos) {
    var btns = [menuButton, confirmButton, undoButton, discardButton, drawButton, selectButton, layerButton, settingsButton, vtBarButton];
    try {
      var kids = menuButton.parent ? menuButton.parent.children : [];
      for (var k = 0; k < kids.length; k++) {
        var c = kids[k];
        if (btns.indexOf(c) < 0 && typeof c.clicked === "function") btns.push(c);
      }
    } catch (e) { log("Getting toolbar buttons failed: " + e); }
    for (var i = 0; i < btns.length; i++) {
      var b = btns[i];
      if (!b || !b.visible || !b.enabled || b.width <= 0) continue;
      var q = b.mapToItem(overlay, 0, 0);
      if (pos.x >= q.x && pos.x <= q.x + b.width && pos.y >= q.y && pos.y <= q.y + b.height) return b;
    }
    return null;
  }

  // ---- 保存 ----
  // 種別ボタンの上か(ボタン操作が下の地図にも届くことがあるため、そこでは描かない)
  function onPalette(pos) {
    if (!palette.visible) return false;
    // 一覧は地図の入れ物の子(v1.39.2)なので、描画用の層の座標から一覧の座標に直して調べる
    var q = pos;
    try { q = palette.mapFromItem(overlay, pos.x, pos.y); } catch (e) { q = { x: pos.x - palette.x, y: pos.y - palette.y }; }
    return q.x >= 0 && q.x <= palette.width && q.y >= 0 && q.y <= palette.height;
  }

  // レイヤ名の帯の上か(v1.48)。ボタンの間を押しても、下の地図には描かない
  function onBar(pos) {
    if (!bar.visible) return false;
    try {
      var q = bar.mapFromItem(overlay, pos.x, pos.y);
      return q.x >= 0 && q.x <= bar.width && q.y >= 0 && q.y <= bar.height;
    } catch (e) { return false; }
  }

  // QField の地物の一覧のパネル(objectName featureForm)の上か(v1.47、#33)。
  // 「選択した地物を処理」もこのパネルの中に出る(QField 4.4 の QfFeatureListForm の状態 ProcessingAlgorithmsList / Form)。
  // パネルはペンの操作を奪わないので、描画用の層も同じ操作を受け取り、パネルを透かして描いていた。
  function onQfPanel(pos) {
    try {
      var ff = iface.findItemByObjectName("featureForm");
      if (!ff || !ff.visible || ff.state === "Hidden" || ff.width <= 0 || ff.height <= 0) return false;
      var q = ff.mapToItem(overlay, 0, 0);
      return pos.x >= q.x && pos.x <= q.x + ff.width && pos.y >= q.y && pos.y <= q.y + ff.height;
    } catch (e) { return false; }
  }

  // 今のモードの出力先レイヤ。形が合わなければ null。
  function currentLayer() {
    if (mode === "") return null;
    var layer = layerByName(cfg[mode].layer);
    if (!layer) { toast(tl("出力先レイヤが見つかりません: ", "Output layer not found: ") + cfg[mode].layer); return null; }
    var t = 0;
    try { t = layer.wkbType(); } catch (e) {}
    if (!wkbMatches(mode, t)) { toast(tl("出力先の形が合いません: ", "Output layer has a different geometry type: ") + layer.name); return null; }
    return layer;
  }

  // プロジェクトCRSの点 [{x,y,pt}] を、レイヤCRSに変換する(違うときだけ)。
  function toLayerCrs(verts, layer) {
    try {
      var pc = mapCanvas.mapSettings.destinationCrs, lc = layer.crs;
      // マークアップの仮のレイヤは CRS が空だった(v1.42 の実機ログ)。形は WGS84 なので WGS84 にする(v1.42.1)
      try { if (layer.customProperty("QField/is_markup_collection") === true) lc = CoordinateReferenceSystemUtils.wgs84Crs(); } catch (e0) {}
      if (pc.authid === lc.authid) return verts;
      var out = [];
      for (var i = 0; i < verts.length; i++) {
        var rp = GeometryUtils.reprojectPoint(verts[i].pt, pc, lc);
        out.push({ x: rp.x, y: rp.y });
      }
      log("CRS transform " + pc.authid + " → " + lc.authid);
      return out;
    } catch (e) {
      log("CRS transform failed (left untransformed): " + e);
      toast(tl("注意: CRSが違うため位置がずれる可能性があります", "Note: CRS differs, positions may be shifted"));
      return verts;
    }
  }

  // QField の編集モード(#16)。stateMachine.state の変化を受けて、ツールのボタンをグレーにし、
  // オンのツールはオフにする(ペンの操作を受け取って QField の編集の邪魔をしないように)。
  // 閲覧モードに戻っても、ツールは自動でオンにしない
  property var qfStateMachine: null
  property bool qfEditMode: false
  function attachStateMachine() {
    if (qfStateMachine) return;
    try { qfStateMachine = iface.findItemByObjectName("stateMachine"); } catch (e) {}
    if (qfStateMachine) onQfStateChanged();
    else log("stateMachine not found (no edit-mode graying)");
  }
  function onQfStateChanged() {
    var st = safe(function() { return qfStateMachine.state; });
    var editing = st === "digitize";
    if (editing !== qfEditMode)
      log("QField mode: " + st + (editing ? " -> tool buttons grayed out" : " -> tool buttons restored"));
    qfEditMode = editing;
    if (editing) layerPopup.close();
    if (editing && mode !== "") {
      log(modeName(mode) + " off (edit mode)");
      if (vertexCount > 0) {
        log("Edit mode: discarded " + vertexCount + " vertices in progress");
        toast(tl("編集モードのため描きかけを破棄しました", "Unfinished shape discarded: QField switched to edit mode"));
      }
      mode = "";
      clearVertices();
      syncPalette();
    }
  }
  Connections {
    target: plugin.qfStateMachine
    ignoreUnknownSignals: true
    function onStateChanged() { plugin.onQfStateChanged(); }
  }

  // WKT から地物を作って保存する。種別フィールドがあれば値を書き込む。属性フォームは開かない。
  // 編集モード(qfEditMode)では QField の描画と干渉するので追加しない
  function saveFeature(layer, wkt) {
    if (qfEditMode) {
      toast(tl("QField が編集モードのため追加しません。閲覧モードにしてください", "Not added: QField is in edit mode. Switch to browse mode"));
      log("Edit mode: not adding");
      return false;
    }
    var c = cfg[mode];
    var item = (c.field !== "" && selectedIndex >= 0 && selectedIndex < typeItems.length) ? typeItems[selectedIndex] : null;
    log("Save: " + modeName(mode) + " " + layer.name + " type=" + (item ? item.label + "(" + item.value + ")" : "none"));
    try {
      layer.startEditing();
      var geom = GeometryUtils.createGeometryFromWkt(wkt);
      var feature = FeatureUtils.createFeature(layer, geom);
      if (item) {
        var fidx = -1;
        try { fidx = feature.fields.names.indexOf(c.field); } catch (e1) {}
        if (fidx < 0) fidx = fieldNames(layer).indexOf(c.field);
        if (fidx >= 0) feature.setAttribute(fidx, item.value);
        else log("Type field not found: " + c.field);
      }
      LayerUtils.addFeature(layer, feature);
      var committed = layer.commitChanges();
      if (!committed) {
        var errs = "";
        try { errs = layer.commitErrors(); } catch (e2) {}
        log("commitErrors=" + errs);
        try { layer.rollBack(); } catch (e3) {}
        toast(tl("保存に失敗しました", "Failed to save"));
        return false;
      }
      try { layer.triggerRepaint(); } catch (e4) {}
      return true;
    } catch (e5) {
      log("Exception while saving: " + e5);
      toast(tl("保存でエラーが起きました", "An error occurred while saving"));
    }
    return false;
  }

  function screenToMap(pos) {
    try { return mapCanvas.mapSettings.screenToCoordinate(Qt.point(pos.x, pos.y)); }
    catch (e) { log("screenToCoordinate exception: " + e); return null; }
  }

  // ---- ポイント ----
  function stampAt(pos) {
    if (onPalette(pos)) return;
    watchFeatureList();
    if (cfg.point.field !== "" && (selectedIndex < 0 || selectedIndex >= typeItems.length)) {
      toast(tl("種別が読めていません(帯の右端の設定を確認)", "Types not loaded (check the layer settings)"));
      return;
    }
    var pt = screenToMap(pos);
    if (!pt) return;
    saveVerts("point", [{ x: pt.x, y: pt.y, pt: pt }]);
  }

  // 出力先に保存する入り口(v1.41)。kind: point / line / polygon、verts: プロジェクトCRSの点 [{x,y,pt}]。
  // 出力先がマークアップならマークアップに、そうでなければレイヤに保存する。保存できたら true
  function saveVerts(kind, verts) {
    if (isMarkup(cfg[mode].layer)) return saveMarkup(kind, verts);
    var layer = currentLayer();
    if (!layer) return false;
    var t = 0;
    try { t = layer.wkbType(); } catch (e) {}
    var lv = toLayerCrs(verts, layer);
    var wkt = kind === "point" ? buildPointWkt(lv[0].x, lv[0].y, t)
            : kind === "polygon" ? buildPolygonWkt(lv, t) : buildLineWkt(lv, t);
    return saveFeature(layer, wkt) === true;
  }

  // ---- ライン ----
  // 画面座標 (0, 0) は位置が取れなかったときの値として捨てる。
  property bool lineIgnored: false   // 種別ボタンの上で書き始めた線は無視する

  function addVertex(pos, force) {
    if (!pos || isNaN(pos.x) || isNaN(pos.y)) return;
    if (pos.x === 0 && pos.y === 0) return;
    var n = pendingVertices.length;
    if (!force && n > 0) {
      var last = pendingVertices[n - 1];
      var dx = pos.x - last.sx, dy = pos.y - last.sy;
      if (dx * dx + dy * dy < minPixelStep * minPixelStep) return;
    }
    var pt = screenToMap(pos);
    if (!pt) return;
    pendingVertices.push({ x: pt.x, y: pt.y, pt: pt, sx: pos.x, sy: pos.y });
    previewCanvas.requestPaint();
  }

  function strokeStart(pos) {
    pendingVertices = [];
    lineIgnored = !!(pos && onPalette(pos));
    if (!lineIgnored) addVertex(pos, true);
  }

  function strokeMove(pos) { if (!lineIgnored) addVertex(pos, false); }

  // ペンを離した瞬間に確定する。
  function strokeEnd() {
    var verts = pendingVertices;
    pendingVertices = [];
    previewCanvas.requestPaint();
    if (lineIgnored) { lineIgnored = false; return; }
    var isPoly = mode === "polygon";
    if (verts.length < (isPoly ? 3 : 2)) {   // タップや短すぎる線は保存しない
      if (isPoly && verts.length > 0) toast(tl("ポリゴンには3点以上が必要です", "A polygon needs at least 3 points"));
      return;
    }
    saveShape(verts);
  }

  // ライン/ポリゴンを保存する(フリーハンドと頂点を置く描き方で共通)。保存できたら true
  function saveShape(verts) {
    var isPoly = mode === "polygon";
    if (cfg[mode].field !== "" && (selectedIndex < 0 || selectedIndex >= typeItems.length)) {
      toast(tl("種別が読めていません(帯の右端の設定を確認)", "Types not loaded (check the layer settings)"));
      return false;
    }
    if (isPoly) {
      // 今の画面座標で判定する(地図の座標系によらず、見たままの形で判定するため)
      var sv = [];
      for (var k = 0; k < verts.length; k++) { var q = toScreen(verts[k]); sv.push({ x: q.x, y: q.y }); }
      var hit = findSelfIntersection(sv);
      if (hit) {
        log("Self-intersection: edge " + hit[0] + " and edge " + hit[1] + " (vertices=" + verts.length + ")");
        toast(tl("自己交差しているため保存しませんでした", "Not saved: the polygon intersects itself"));
        return false;
      }
    }
    return saveVerts(isPoly ? "polygon" : "line", verts);
  }

  // ---- 頂点を置いて描く(#19) ----
  function clearVertices() {
    pendingVertices = [];
    vertexCount = 0;
    previewCanvas.requestPaint();
  }
  // タップした位置に頂点を1つ置く(ペンのタップ、または「指でも描く」の指のタップ)
  function addVertexTap(pos) {
    if (!pos || onPalette(pos)) return;
    // タップを QField が「地物を調べる」操作として受け取り、一覧を開くので見張る
    watchFeatureList();
    addVertex(pos, true);
    vertexCount = pendingVertices.length;
    log("Vertex placed: #" + vertexCount + "");
  }
  function undoVertex() {
    if (pendingVertices.length === 0) return;
    pendingVertices.pop();
    vertexCount = pendingVertices.length;
    previewCanvas.requestPaint();
    log("Undo: " + vertexCount + " left");
  }
  function discardVertices() {
    log("Discard: " + vertexCount + " vertices");
    clearVertices();
  }
  function commitVertices() {
    var n = pendingVertices.length;
    if (n < vertexMin) {
      toast(mode === "polygon" ? tl("ポリゴンには3点以上が必要です", "A polygon needs at least 3 points")
                               : tl("ラインには2点以上が必要です", "A line needs at least 2 points"));
      return;
    }
    var verts = pendingVertices.slice();
    if (saveShape(verts)) {
      log("Confirm: " + n + " vertices");
      clearVertices();
    } else {
      log("Could not confirm, keeping vertices (" + n + ")");
    }
  }

  // ---- 範囲選択 ----
  // 対象レイヤ。「出力先」なら最後に使った描画モードの出力先、「レイヤ」なら選んだレイヤ。
  // 出力先がマークアップなら { isMarkupTarget: true, name, col }(v1.42)。レイヤは選ぶ直前に markupSelectLayer で取る。
  function selectLayer() {
    if (cfg.select.target === "layer") return layerByName(cfg.select.layer);
    var out = cfg[lastDrawMode].layer;
    if (isMarkup(out) && markupAvailable()) {
      var col = markupCollection(false, out);
      return col ? { isMarkupTarget: true, name: tl("マークアップ: ", "Markups: ") + col.name, col: col } : null;
    }
    return layerByName(out);
  }
  // マークアップのコレクションの仮のレイヤ(memory、EPSG:4326)を取る(v1.42 で実機確認)。
  // QField の地物一覧のモデルに setFeatures(collection) で全部を入れ、1件選んで selectedLayer から取る。
  // 仮のレイヤはマークアップを足すたびに作り直されるので、選ぶたびに取り直す。
  function markupSelectLayer(col) {
    var fm = featureFormAndModel();
    var model = fm.model;
    if (!model) return null;
    var vl = null;
    try {
      resetFeatureForm(fm, "markup layer lookup");
      model.setFeatures(col);
      var n = model.rowCount();
      log("Markup select: setFeatures(collection) rows=" + n);
      if (n > 0) {
        model.clearSelection();
        model.toggleSelectedItem(0);
        vl = model.selectedLayer;
        model.clearSelection();
      }
    } catch (e) { log("Markup select: lookup exception: " + e); }
    log("Markup select: layer=" + (vl ? safe(function() { return vl.name; }) + " crs=" + safe(function() { return vl.crs.authid; }) : "none"));
    return vl;
  }

  // ベクタレイヤ名の一覧(範囲選択の対象用。非表示も含む)。
  function vectorLayerNames() {
    return allVectorLayers().map(function(o) { return o.name; });
  }

  function lassoStart(pos) {
    pendingVertices = [];
    addVertex(pos, true);
  }

  function lassoMove(pos) { addVertex(pos, false); }

  // ペンを離した瞬間に、始点と終点を結んで閉じた範囲で選択する。
  function lassoEnd() {
    var verts = pendingVertices;
    pendingVertices = [];
    previewCanvas.requestPaint();
    // 編集モードでは選択も QField の編集と干渉するので、何もしない(v1.22)
    if (qfEditMode) {
      toast(tl("QField が編集モードのため選択しません。閲覧モードにしてください", "Not selected: QField is in edit mode. Switch to browse mode"));
      log("Edit mode: not selecting");
      return;
    }
    if (verts.length < 3) { clearSelection("just a touch"); return; }
    // 画面上で小さすぎる範囲(ペンが軽く触れただけ)は無視する。一覧はそのまま残す
    var minX = 1e9, maxX = -1e9, minY = 1e9, maxY = -1e9;
    var sv = [];
    for (var q = 0; q < verts.length; q++) {
      minX = Math.min(minX, verts[q].sx); maxX = Math.max(maxX, verts[q].sx);
      minY = Math.min(minY, verts[q].sy); maxY = Math.max(maxY, verts[q].sy);
      sv.push({ x: verts[q].sx, y: verts[q].sy });
    }
    if (maxX - minX < 15 && maxY - minY < 15) { clearSelection("small area " + Math.round(maxX - minX) + "x" + Math.round(maxY - minY) + "px"); return; }
    var hit = findSelfIntersection(sv);
    if (hit) log("Selection area self-intersects -> fixed with make_valid");
    var layer = selectLayer();
    if (layer && layer.isMarkupTarget) {
      layer = markupSelectLayer(layer.col);
      if (!layer) { resetFeatureForm(featureFormAndModel(), "no markups"); toast(tl("範囲選択: 0件", "Select: 0 features")); return; }
    }
    if (!layer) { toast(tl("範囲選択の対象レイヤが見つかりません", "Select target layer not found")); return; }
    var lv = toLayerCrs(verts, layer);
    var parts = [];
    for (var i = 0; i < lv.length; i++) parts.push(lv[i].x + " " + lv[i].y);
    parts.push(lv[0].x + " " + lv[0].y);
    var wkt = "POLYGON((" + parts.join(", ") + "))";
    // 自己交差した範囲でも判定できるよう make_valid() で補正する
    var expr = "intersects($geometry, make_valid(geom_from_wkt('" + wkt + "')))";
    trySelect(layer, expr, verts.length);
  }

  function featureFormAndModel() {
    var ff = null, model = null;
    try { ff = iface.findItemByObjectName("featureForm"); model = ff ? ff.model : null; }
    catch (e) { log("featureForm lookup exception: " + e); }
    return { ff: ff, model: model };
  }

  // 地物の一覧を空にして閉じる(選択の解除)。
  // 一覧が0件で開いたままだと、次の setFeatures が0件になることがあった(v1.0 の実機)。
  function resetFeatureForm(fm, why) {
    var ff = fm.ff, model = fm.model;
    log("Closing list (" + why + "): previous state=" + safe(function() { return ff.state; }) +
        " count=" + safe(function() { return model.count; }) +
        " selected=" + safe(function() { return model.selectedCount; }) +
        " multi=" + safe(function() { return ff.multiSelection; }));
    try { model.clearSelection(); } catch (e1) { log("clearSelection failed: " + e1); }
    try { ff.multiSelection = false; } catch (e2) { log("multiSelection=false failed: " + e2); }
    try { model.clear(); } catch (e3) { log("model.clear failed: " + e3); }
    try { ff.state = "Hidden"; } catch (e4) { log("state=Hidden failed: " + e4); }
    log("After closing list: state=" + safe(function() { return ff.state; }) + " count=" + safe(function() { return model.count; }));
  }

  // ポイントを置いたとき、QField がそのタップで地物の一覧を開く(v1.17 の実機ログ: 置いた直後に
  // state=FeatureList)。置く前に一覧が閉じていた場合だけ、約1.2秒の間 featureForm の state を見張り、
  // 開いたらその場で閉じる(v1.19: タイマーで見ると一瞬見えるので、state の変化を直接受ける)。
  // 自分で開いていた一覧は閉じない。QField の pointHandler を止めても防げなかった(v1.18)。
  property var watchedForm: null
  property bool listWatching: false
  function watchFeatureList() {
    var fm = featureFormAndModel();
    var st = safe(function() { return fm.ff.state; });
    if (!fm.ff || st !== "Hidden") { listWatching = false; return; }
    watchedForm = fm.ff;
    listWatching = true;
    listWatchTimer.restart();
  }
  // state の変化を受けたその場で閉じると、QField 側の処理が後から開き直して、空の一覧が
  // 残った(v1.19 の実機ログ: 閉じた後も state=FeatureList count=0)。QField の処理が終わるのを
  // 待ってから閉じ(Qt.callLater)、まだ開いていれば少し後にもう一度閉じる(v1.20)
  function closeOpenedList(st) {
    listWatching = false;
    listWatchTimer.stop();
    log("Closing the list opened by a pen tap (state=" + st + ")");
    Qt.callLater(function() {
      resetFeatureForm(featureFormAndModel(), "pen tap");
      listRecheckTimer.restart();
    });
  }
  Timer {
    id: listRecheckTimer
    interval: 60
    onTriggered: {
      var fm = plugin.featureFormAndModel();
      var st = plugin.safe(function() { return fm.ff.state; });
      if (fm.ff && st !== "Hidden") plugin.resetFeatureForm(fm, "pen tap, recheck");
    }
  }
  Connections {
    target: plugin.watchedForm
    ignoreUnknownSignals: true
    function onStateChanged() {
      if (!plugin.listWatching) return;
      var st = plugin.safe(function() { return plugin.watchedForm.state; });
      if (st !== "Hidden") plugin.closeOpenedList(st);
    }
  }
  Timer {
    id: listWatchTimer
    interval: 1200
    onTriggered: {
      // 念のため最後に一度だけ確かめる
      if (!plugin.listWatching) return;
      var st = plugin.safe(function() { return plugin.watchedForm.state; });
      if (st !== "Hidden") plugin.closeOpenedList(st + " timeout check");
      plugin.listWatching = false;
    }
  }

  // ペンで軽く触れたとき: 選択を解除して一覧を閉じる
  function clearSelection(why) {
    var fm = featureFormAndModel();
    if (fm.ff && fm.model) resetFeatureForm(fm, why);
  }

  // QField の地物一覧に範囲内の地物を出し、すべて選択状態にする。
  // (featureForm.model の setFeatures / clearSelection / toggleSelectedItem を使う。実機で確認済み)
  function trySelect(layer, expr, nVerts) {
    var fm = featureFormAndModel();
    var ff = fm.ff, model = fm.model;
    if (!ff || !model) { toast(tl("一覧に出せませんでした(ログを確認)", "could not list features (see log)")); return; }
    // 前の一覧を空にして閉じてから選び直す
    resetFeatureForm(fm, "reselect");
    var listed = false;
    try { model.setFeatures(layer, expr); listed = true; }
    catch (e2) { log("Select: setFeatures failed: " + e2); }
    var n = 0;
    try { n = model.rowCount(); } catch (e5) {}
    log("Select: " + layer.name + " vertices=" + nVerts + " -> after setFeatures count=" + safe(function() { return model.count; }) + " rowCount=" + n);
    if (!listed) {
      toast(tl("一覧に出せませんでした(ログを確認)", "could not list features (see log)"));
      return;
    }
    if (n === 0) {
      // 0件なら一覧は出さない
      resetFeatureForm(fm, "0 features");
      toast(tl("範囲選択: 0件", "Select: 0 features"));
      return;
    }
    try { ff.state = "FeatureList"; } catch (e3) { log("Setting featureForm.state failed: " + e3); }
    try { ff.multiSelection = true; } catch (e4) { log("Setting multiSelection failed: " + e4); }
    // 前回の選択が残っていると toggleSelectedItem で逆に外れるので、先に全部外す
    try { model.clearSelection(); } catch (e45) { log("clearSelection failed: " + e45); }
    for (var i = 0; i < n; i++) {
      try { model.toggleSelectedItem(i); }
      catch (e6) { log("toggleSelectedItem(" + i + ") failed: " + e6); break; }
    }
    log("Select: selected " + safe(function() { return model.selectedCount; }) + "/" + n + " state=" + safe(function() { return ff.state; }));
    toast(tl("範囲選択: ", "Select: ") + n + tl("件", " features"));
  }

  function toScreen(v) {
    try {
      var p = mapCanvas.mapSettings.coordinateToScreen(v.pt);
      if (p && !isNaN(p.x)) return p;
    } catch (e) {}
    return Qt.point(v.sx, v.sy);
  }

  // ---- 地図の上に重ねる入力層 ----
  Item {
    id: overlay
    parent: plugin.mapCanvas
    anchors.fill: parent
    z: 1000
    visible: plugin.mode !== ""
    // 設定画面を開いている間は止める(v1.43)。止めないと、画面の項目を押したペンをここが取り、後ろの地図に描いていた
    enabled: plugin.mode !== "" && !plugin.dialogOpen
    // ペンで押したプラグインのボタン(v1.16)。押している間は描かない
    property var uiButton: null
    // QField のパネルの上で始まった操作(描かずに無視する、v1.47)
    property bool panelGesture: false
    // ペンで種別ボタンの一覧をスクロールしているか(v1.30、#12)。一覧の Flickable は指でしか動かないので、
    // 一覧の上で始まったペンの操作をここで受けて、上下の移動で一覧を動かす。タップは一覧の TapHandler が選択する。
    property bool paletteScroll: false
    property real paletteStartY: 0
    property real palettePressY: 0
    // 離したときの速さを求めるための、直近のペンの位置と時刻(v1.31: 指と同じく慣性で動かす)
    property var paletteSamples: []
    property real paletteVel: 0   // ならした速さ(px/秒、v1.34)
    property bool uiHeld: false
    Timer {
      id: uiHoldTimer
      interval: 700
      onTriggered: {
        if (overlay.uiButton) { overlay.uiHeld = true; var b = overlay.uiButton; Qt.callLater(function() { b.pressAndHold(); }); }
      }
    }

    // ---- 1回の操作(押してから離すまで)の状態 ----
    property bool gestureFinger: false   // 指で操作しているか
    property bool gestureMulti: false    // 2本目の指が触れたか(地図操作とみなして描きかけを捨てる)
    property var pointPos: null          // ポイントを置く位置(最初の有効な位置)
    property real movedMax: 0            // 最初の位置からの最大移動量(px)
    property var startPos: null          // 移動量を測る基準(最初に得た有効な位置)

    // 指の本数を数える(passive に見るだけで、地図の操作は奪わない)
    property int touchCount: (touchProbe1.active ? 1 : 0) + (touchProbe2.active ? 1 : 0)
    onTouchCountChanged: {
      // 指が全部離れたら、2本指の印を消す(タップ用の判定のため)
      if (touchCount === 0 && !penHandler.active) Qt.callLater(function() { if (overlay.touchCount === 0) overlay.gestureMulti = false; });
      if (touchCount >= 1) gestureFinger = true;
      if (touchCount >= 2 && !gestureMulti) {
        gestureMulti = true;
        // 頂点を置く描き方では、地図を動かしても頂点を残す
        if (!plugin.vertexMode && plugin.pendingVertices.length > 0) {
          plugin.pendingVertices = [];
          previewCanvas.requestPaint();
          plugin.log("Second finger -> map gesture, discarding the stroke");
        }
      }
    }
    PointHandler { id: touchProbe1; acceptedDevices: PointerDevice.TouchScreen }
    PointHandler { id: touchProbe2; acceptedDevices: PointerDevice.TouchScreen }

    function validPos(p) { return p && !isNaN(p.x) && !(p.x === 0 && p.y === 0); }

    // 指でポイントを置く。ドラッグ用の仕組みは指が動かないと反応しないため、タップ用の仕組みで受ける。
    // 押した時点で受け取る(地図のタップ=地物の識別に渡さない)。2本指の地図操作には横取りを許す。
    TapHandler {
      id: fingerTap
      enabled: (plugin.mode === "point" || plugin.vertexMode) && plugin.fingerAllowed
      acceptedDevices: PointerDevice.TouchScreen
      gesturePolicy: TapHandler.ReleaseWithinBounds
      onTapped: function(eventPoint) {
        var p = eventPoint.position, pp = eventPoint.pressPosition;
        var moved = Math.sqrt((p.x - pp.x) * (p.x - pp.x) + (p.y - pp.y) * (p.y - pp.y));
        if (overlay.gestureMulti) { plugin.log("Two-finger gesture, not placing"); overlay.gestureMulti = false; return; }
        if (moved >= 20) { plugin.log("Finger moved, not placing"); return; }
        var at = overlay.validPos(pp) ? pp : (overlay.validPos(p) ? p : null);
        if (!at) return;
        if (plugin.onBar(at)) return;
        if (plugin.onQfPanel(at)) { plugin.log("Tap on a QField panel, not placing"); return; }
        if (plugin.vertexMode) plugin.addVertexTap(at);
        else plugin.stampAt(at);
      }
    }

    // 書いている線のプレビュー。地図座標で持っているので、地図を動かしても追従する。
    Canvas {
      id: previewCanvas
      anchors.fill: parent
      onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        var vs = plugin.pendingVertices;
        if (vs.length < 1) return;
        var isSel = plugin.mode === "select";
        ctx.lineWidth = isSel ? 2 : 3;
        ctx.strokeStyle = isSel ? "#007aff" : "#ff3b30";
        ctx.lineJoin = "round";
        ctx.lineCap = "round";
        ctx.beginPath();
        for (var i = 0; i < vs.length; i++) {
          var p = plugin.toScreen(vs[i]);
          if (i === 0) ctx.moveTo(p.x, p.y); else ctx.lineTo(p.x, p.y);
        }
        if (vs.length === 1) { var p0 = plugin.toScreen(vs[0]); ctx.lineTo(p0.x + 0.1, p0.y); }
        var isPolyMode = plugin.mode === "polygon";
        if (plugin.vertexMode) {
          // 頂点を置く描き方: 線と頂点の丸。ポリゴンは最後の頂点から始点へ戻る辺を点線で描く
          ctx.stroke();
          var pts = [];
          for (var j = 0; j < vs.length; j++) pts.push(plugin.toScreen(vs[j]));
          if (isPolyMode && vs.length > 2) {
            ctx.fillStyle = "rgba(255, 59, 48, 0.12)";
            ctx.beginPath();
            for (var f = 0; f < pts.length; f++) { if (f === 0) ctx.moveTo(pts[f].x, pts[f].y); else ctx.lineTo(pts[f].x, pts[f].y); }
            ctx.closePath();
            ctx.fill();
            var a = pts[pts.length - 1], b = pts[0];
            var dx = b.x - a.x, dy = b.y - a.y, len = Math.sqrt(dx * dx + dy * dy);
            ctx.lineWidth = 2;
            ctx.beginPath();
            for (var d = 0; d < len; d += 12) {
              var e = Math.min(d + 6, len);
              ctx.moveTo(a.x + dx * d / len, a.y + dy * d / len);
              ctx.lineTo(a.x + dx * e / len, a.y + dy * e / len);
            }
            ctx.stroke();
          }
          ctx.fillStyle = "#ffffff";
          ctx.lineWidth = 2;
          for (var k = 0; k < pts.length; k++) {
            ctx.beginPath();
            ctx.arc(pts[k].x, pts[k].y, k === pts.length - 1 ? 6 : 4.5, 0, Math.PI * 2);
            ctx.fill();
            ctx.stroke();
          }
          return;
        }
        if ((isSel || isPolyMode) && vs.length > 2) {
          ctx.closePath();
          ctx.fillStyle = isSel ? "rgba(0, 122, 255, 0.15)" : "rgba(255, 59, 48, 0.15)";
          ctx.fill();
        }
        ctx.stroke();
      }
    }

    // ペンで描く。入力方法で指でも描ける場合は指1本も受け付ける(2本指は地図の操作に渡す)。
    DragHandler {
      id: penHandler
      target: null
      dragThreshold: 0
      // ポイントの指はタップ用の仕組み(fingerTap)で受けるので、ここはペンだけ
      // 頂点を置く描き方では、指のドラッグは地図の移動に渡す(指のタップは fingerTap で受ける)
      acceptedDevices: (plugin.fingerAllowed && plugin.mode !== "point" && !plugin.vertexMode) ? PointerDevice.AllDevices : PointerDevice.Stylus
      // 横取りは、指が2本触れているとき(2本指の地図操作)だけ許す。
      // 常に許すと、ペンで描いている途中に QField 側に横取りされて線が切れる(v0.12 の実機ログ)
      grabPermissions: overlay.touchCount >= 2
                       ? (PointerHandler.CanTakeOverFromAnything | PointerHandler.ApprovesTakeOverByAnything)
                       : PointerHandler.CanTakeOverFromAnything
      onActiveChanged: {
        if (active) {
          var p = centroid.pressPosition;
          var c = centroid.position;
          // 「2本指」の印は描き始めの時点の指の本数で決め直す(前の操作の印を残さない)
          overlay.gestureMulti = overlay.touchCount >= 2;
          overlay.movedMax = 0;
          overlay.pointPos = overlay.validPos(p) ? Qt.point(p.x, p.y) : null;
          // 指では押した位置が当てにならないことがあるので、今の位置を基準にする
          overlay.startPos = overlay.validPos(c) ? Qt.point(c.x, c.y) : overlay.pointPos;
          if (overlay.touchCount > 0 && overlay.startPos) overlay.pointPos = overlay.startPos;
          // ボタンの上なら描かずに、ボタンの操作として扱う
          var ub = overlay.touchCount > 0 ? null : plugin.buttonAt(p);
          if (ub) {
            overlay.uiButton = ub;
            overlay.uiHeld = false;
            uiHoldTimer.restart();
            plugin.log("Button pressed with the pen");
            return;
          }
          if (plugin.onBar(p)) { overlay.panelGesture = true; return; }
          if (plugin.onQfPanel(p)) {
            overlay.panelGesture = true;
            plugin.log("Started on a QField panel (" + plugin.safe(function() { return iface.findItemByObjectName("featureForm").state; }) + "), not drawing");
            return;
          }
          if (overlay.touchCount === 0 && plugin.onPalette(p)) {
            paletteCoast.stop();   // 慣性で動いている途中なら止める
            overlay.paletteScroll = true;
            overlay.paletteStartY = paletteFlick.contentY;
            overlay.palettePressY = p.y;
            overlay.paletteSamples = [{ y: p.y, t: Date.now() }];
            overlay.paletteVel = 0;
            return;
          }
          if (plugin.vertexMode) return;   // 頂点はペンを離したときに置く
          if (plugin.mode === "line" || plugin.mode === "polygon") plugin.strokeStart(p);
          else if (plugin.mode === "select") plugin.lassoStart(p);
        } else {
          if (overlay.panelGesture) {
            overlay.panelGesture = false;
            overlay.pointPos = null;
            overlay.startPos = null;
            return;
          }
          if (overlay.paletteScroll) {
            overlay.paletteScroll = false;
            // 離す直前の速さ(px/秒)。v1.31〜v1.33 は直近 100ms の平均で、払うと加速しているぶん遅めに出て、
            // 離した瞬間に引っかかって見えた。v1.34 は動くたびに求めた速さを、新しいほど重く見てならす(paletteVel)。
            // ペンを止めてから離したときは 0 にする。
            var now = Date.now(), ss = overlay.paletteSamples;
            var last = ss.length > 0 ? ss[ss.length - 1] : null;
            var v = (last && now - last.t <= 50) ? overlay.paletteVel : 0;
            overlay.paletteSamples = [];
            overlay.paletteVel = 0;
            if (overlay.movedMax >= 10) {
              if (Math.abs(v) >= 100) paletteCoast.start2(v);
              plugin.log("Type list scrolled with the pen: y=" + Math.round(paletteFlick.contentY) + " release speed=" + Math.round(v) + "px/s");
            }
            overlay.pointPos = null;
            overlay.startPos = null;
            return;
          }
          if (overlay.uiButton) {
            uiHoldTimer.stop();
            var b = overlay.uiButton, held = overlay.uiHeld;
            overlay.uiButton = null;
            overlay.uiHeld = false;
            overlay.pointPos = null;
            overlay.startPos = null;
            if (!held) Qt.callLater(function() { b.clicked(); });
            return;
          }
          // 帯のボタンを押したのと同じ操作、または位置が一度も取れなかった操作は、描画にも選択にも使わない(v1.49)
          if (Date.now() - plugin.penButtonAt < 150 || (!overlay.pointPos && !overlay.startPos && overlay.movedMax === 0)) {
            if (!plugin.vertexMode && plugin.pendingVertices.length > 0) { plugin.pendingVertices = []; previewCanvas.requestPaint(); }
            plugin.lineIgnored = false;
            plugin.log("Pen press on a button, not used on the map");
            overlay.gestureMulti = false;
            overlay.gestureFinger = overlay.touchCount > 0;
            overlay.pointPos = null;
            overlay.startPos = null;
            return;
          }
          var multi = overlay.gestureMulti, finger = overlay.gestureFinger;
          if (multi) {
            // 2本指の操作だったので何もしない
            plugin.pendingVertices = [];
            previewCanvas.requestPaint();
            plugin.log("Two-finger gesture, not saving");
          } else if (plugin.vertexMode) {
            // ペンのタップで頂点を置く。引きずったときは何もしない
            if (overlay.pointPos && overlay.movedMax < 20) plugin.addVertexTap(overlay.pointPos);
            else plugin.log("Pen moved, not placing a vertex (" + Math.round(overlay.movedMax) + "px)");
          } else if (plugin.mode === "point") {
            // 指のときは、ほぼ動かさずに離したときだけ置く(地図を動かす操作と区別する)
            if (overlay.pointPos && (!finger || overlay.movedMax < 20)) plugin.stampAt(overlay.pointPos);
            else if (finger) plugin.log("Finger moved, not placing a point (" + Math.round(overlay.movedMax) + "px)");
          } else if (plugin.mode === "line" || plugin.mode === "polygon") {
            // ペンでタップしただけのときも、QField が地物の一覧を開くので見張る(v1.21)
            plugin.watchFeatureList();
            plugin.strokeEnd();
          } else if (plugin.mode === "select") {
            plugin.lassoEnd();
          }
          overlay.gestureMulti = false;
          overlay.gestureFinger = overlay.touchCount > 0;
          overlay.pointPos = null;
          overlay.startPos = null;
        }
      }
      // 注意: canceled は離した後にも届くことがあるので、ここでは「2本指」の印を付けない(v0.12 の不具合)
      onCentroidChanged: {
        if (!active || overlay.uiButton || overlay.panelGesture) return;
        var p = centroid.position;
        if (overlay.paletteScroll) {
          if (!overlay.validPos(p)) return;
          var dy = p.y - overlay.palettePressY;
          overlay.movedMax = Math.max(overlay.movedMax, Math.abs(dy));
          var maxY = Math.max(0, paletteFlick.contentHeight - paletteFlick.height);
          paletteFlick.contentY = Math.max(0, Math.min(maxY, overlay.paletteStartY - dy));
          var ps = overlay.paletteSamples, tnow = Date.now();
          var prev = ps.length > 0 ? ps[ps.length - 1] : null;
          if (prev && tnow - prev.t >= 4) {
            var vi = (p.y - prev.y) * 1000 / (tnow - prev.t);
            // 止まっていた後は今の速さから始め、動いている間は直近を重く見る
            overlay.paletteVel = (tnow - prev.t > 60) ? vi : 0.6 * vi + 0.4 * overlay.paletteVel;
            ps.push({ y: p.y, t: tnow });
          } else if (!prev) {
            ps.push({ y: p.y, t: tnow });
          }
          if (ps.length > 20) ps.shift();
          return;
        }
        if (overlay.validPos(p)) {
          if (!overlay.pointPos) overlay.pointPos = Qt.point(p.x, p.y);
          if (!overlay.startPos) overlay.startPos = Qt.point(p.x, p.y);
          var sp = overlay.startPos;
          overlay.movedMax = Math.max(overlay.movedMax, Math.sqrt((p.x - sp.x) * (p.x - sp.x) + (p.y - sp.y) * (p.y - sp.y)));
        }
        if (overlay.gestureMulti || plugin.vertexMode) return;
        if (plugin.mode === "line" || plugin.mode === "polygon") plugin.strokeMove(p);
        else if (plugin.mode === "select") plugin.lassoMove(p);
      }
    }
  }

  // 地図が動いたらプレビューを描き直す
  Connections {
    target: plugin.mapCanvas ? plugin.mapCanvas.mapSettings : null
    ignoreUnknownSignals: true
    function onExtentChanged() { if (plugin.mode !== "" && plugin.mode !== "point") previewCanvas.requestPaint(); }
  }

  // ---- 種別ボタン(地図の左側)。「種別なし」のときは出さない ----
  Rectangle {
    id: palette
    parent: plugin.mapContainer
    z: 1001
    visible: plugin.showPalette
    // iPhone 横向きでノッチと重ならないよう、QField の安全領域の左の余白(mainWindow.sceneLeftMargin)だけ右へずらす(v1.28)
    x: 8 + plugin.leftSafeMargin
    // 上は QField のメニューボタンの下から、下は帯の上まで(v1.48)。縮尺と方位のボタンが帯の上にあるときは、その上まで(v1.50、v1.51)。収まる中では画面の中央に置く
    property real areaTop: plugin.topSafeMargin + 62
    property real areaBottom: bar.visible ? Math.min(bar.y, plugin.liftedTop > 0 ? bar.mapBottom - plugin.liftedTop : bar.y) - 8 : (parent ? parent.height - 80 : 600)
    y: Math.max(areaTop, Math.min((parent ? parent.height : 600) / 2 - height / 2, areaBottom - height))
    width: plugin.iconOnly ? 52 : (plugin.iconAndText ? 128 : 100)
    height: Math.max(0, Math.min(paletteColumn.implicitHeight + 12, areaBottom - areaTop))
    radius: 8
    color: "#cc222222"

    // ペンで払ったあとの慣性スクロール。v1.31 の Flickable.flick() は実機で動かず、v1.32 のタイマーでは引っかかったので、
    // v1.33 は画面の描画に合わせて動くアニメーションにする。減速は一定(指と同じ flickDeceleration)なので
    // 速さは直線的に落ち、位置は OutQuad の曲線になる。端で止まる場合は、離したときの速さのまま端までの距離を減速する。
    NumberAnimation {
      id: paletteCoast
      target: paletteFlick
      property: "contentY"
      easing.type: Easing.OutQuad
      property double startedAt: 0
      // 途中で止まったら記録する(引っかかりの原因を探すため、v1.35)
      onStopped: {
        if (Math.abs(paletteFlick.contentY - to) > 1)
          plugin.log("Pen coast stopped early after " + (Date.now() - startedAt) + "ms at y=" + Math.round(paletteFlick.contentY) + " (target " + Math.round(to) + ")");
      }
      // vel: 指の動きと同じ向きの速さ(px/秒)。上へ払うと負で、一覧は下へ進む(contentY が増える)
      function start2(vel) {
        stop();
        var vmax = paletteFlick.maximumFlickVelocity > 0 ? paletteFlick.maximumFlickVelocity : 2500;
        var v = Math.max(-vmax, Math.min(vmax, vel));
        var dec = paletteFlick.flickDeceleration > 0 ? paletteFlick.flickDeceleration : 1500;
        var maxY = Math.max(0, paletteFlick.contentHeight - paletteFlick.height);
        var from0 = paletteFlick.contentY;
        var dist = v * v / (2 * dec);
        var to0 = Math.max(0, Math.min(maxY, from0 - (v > 0 ? dist : -dist)));
        var d = Math.abs(to0 - from0);
        if (d < 1) return;
        from = from0;
        to = to0;
        startedAt = Date.now();
        // OutQuad の出だしの速さは 2×距離÷時間。離したときの速さに合わせる
        duration = Math.max(1, Math.round(2 * d / Math.abs(v) * 1000));
        start();
      }
    }

    Flickable {
      id: paletteFlick
      anchors.fill: parent
      anchors.margins: 6
      contentHeight: paletteColumn.implicitHeight
      clip: true
      // ペンでスクロール中と慣性で動いている間は、指用のスクロールを止める(v1.35)。
      // ペンの操作が指の操作としても届くと、Flickable が自分で位置を直そうとして引っかかるため
      interactive: !overlay.paletteScroll && !paletteCoast.running
      onMovementStarted: { if (paletteCoast.running) plugin.log("Flickable movement during the pen coast"); }

      Column {
        id: paletteColumn
        width: parent.width
        spacing: 4

        Label {
          visible: plugin.typeItems.length === 0
          width: parent.width
          wrapMode: Text.WordWrap
          color: "white"
          text: plugin.tl("種別が読めません。帯の右端の設定を確認", "Types not loaded. Check the layer settings")
        }

        Repeater {
          model: plugin.typeItems.length
          delegate: Rectangle {
            width: paletteColumn.width
            height: plugin.iconOnly ? 40 : 36
            radius: 6
            color: index === plugin.selectedIndex ? Theme.mainColor : "#555555"
            border.color: "white"
            border.width: index === plugin.selectedIndex ? 2 : 0
            property string iconUrl: plugin.showSymbols && plugin.typeItems[index] && plugin.typeItems[index].icon ? plugin.typeItems[index].icon : ""
            // マークアップの色の丸(v1.38)
            Rectangle {
              visible: !!(plugin.typeItems[index] && plugin.typeItems[index].swatch)
              anchors.centerIn: parent
              width: 28
              height: 28
              radius: 14
              color: visible ? plugin.typeItems[index].swatch : "transparent"
              border.color: "white"
              border.width: 1
            }
            // シンボルの絵(凡例から読めたときだけ)
            Image {
              id: symImage
              visible: parent.iconUrl !== ""
              source: parent.iconUrl
              // 絵だけのときは中央に大きめに、文字と並べるときは左に
              x: plugin.iconOnly ? (parent.width - width) / 2 : 4
              anchors.verticalCenter: parent.verticalCenter
              width: plugin.iconOnly ? 30 : 24
              height: plugin.iconOnly ? 30 : 24
              fillMode: Image.PreserveAspectFit
              asynchronous: true
            }
            Text {
              visible: !plugin.iconOnly
              anchors.fill: parent
              anchors.margins: 4
              // 絵と文字のときは、絵の無い種別も文字の位置をそろえる(文字の幅は「文字だけ」と同じ 80px)
              anchors.leftMargin: plugin.iconAndText ? 32 : 4
              text: plugin.typeItems[index] ? plugin.typeItems[index].label : ""
              color: "white"
              font.pixelSize: 14
              font.bold: index === plugin.selectedIndex
              // はみ出る場合は後ろを切る
              elide: Text.ElideRight
              clip: true
              verticalAlignment: Text.AlignVCenter
              horizontalAlignment: plugin.iconAndText ? Text.AlignLeft : Text.AlignHCenter
            }
            TapHandler {
              onTapped: plugin.selectType(index)
            }
          }
        }
      }
    }
  }

  // ---- ツールバーのボタン(1つだけ、v1.48): タップでオン・オフ、長押しで共通の設定 ----
  // 絵はペンで固定。オンの間は色を付ける
  QfToolButton {
    id: menuButton
    iconSource: Qt.resolvedUrl("icon-pen.svg")
    iconColor: plugin.qfEditMode ? "#808080" : "white"
    bgcolor: plugin.barOn && !plugin.qfEditMode ? Theme.mainColor : Theme.darkGray
    round: true
    // ほかのプラグインがツールバーの子から探して呼ぶ(v1.26、Vertex Tuner がパネルを開いたとき)
    function penSketchToolOff(caller) { return plugin.penSketchToolOff(caller); }
    // Vertex Tuner(v2.21 以降)がパネルの開閉を知らせる(v1.49)
    function vertexTunerPanelState(open) { plugin.vertexTunerPanelState(open); }
    onClicked: plugin.powerTap()
    onPressAndHold: { plugin.refreshLanguage(); if (!plugin.inputModeSet) plugin.openFirstRun(); else commonDialog.open(); }
    // QField のボタンはペンに反応しないので、ペンのタップと長押しを受けて同じ動作にする(v1.13)
    TapHandler {
      acceptedDevices: PointerDevice.Stylus
      gesturePolicy: TapHandler.WithinBounds
      grabPermissions: PointerHandler.CanTakeOverFromAnything
      onTapped: parent.clicked()
      onLongPressed: parent.pressAndHold()
    }
  }

  // ---- 帯の位置を決めるための QField の部品 ----
  property var qfForm: null       // 地物の一覧(featureForm)
  property var qfLocation: null   // 現在地ボタン(locationToolbar)
  property var qfCompass: null    // 方位のボタン(compassButton)。地図を回転したときだけ出る
  property var qfScale: null      // 縮尺(QfScaleBar)
  // 帯が QField の縮尺と方位の場所に出ているか(v1.50)。縦持ちで地物の一覧が出ると帯だけ上に移るので、そのときは動かさない
  readonly property bool qfLifted: bar.visible && !bar.formBelow
  // QField は縮尺を下から 10、方位のボタンを下から 54 に固定している。帯が出ている間だけ両方を帯の上に動かし、
  // 帯が消えたら元の位置に戻す(方位は v1.50、縮尺は v1.51)
  readonly property real liftedMargin: bar.mapBottom - bar.y + 4
  readonly property bool scaleLifted: qfLifted && !!qfScale && qfScale.visible
  readonly property real compassMargin: liftedMargin + (scaleLifted ? 44 : 0)
  // 帯の上に動かしたものの上端(下からの高さ)。種別の一覧をその上に収める
  readonly property real liftedTop: qfLifted && qfCompass && qfCompass.visible ? compassMargin + qfCompass.height
                                    : scaleLifted ? liftedMargin + qfScale.height : 0
  // 元の値は覚えずに決めた値へ戻す(v1.52)。帯を出したままプラグインを入れ直すと、前のプラグインが上げた値が残り、
  // 新しいプラグインがそれを元の値と思って、帯を消しても戻らなかった
  readonly property real scaleHome: 10
  readonly property real compassHome: 54
  Binding {
    target: plugin.qfScale ? plugin.qfScale.anchors : null
    property: "bottomMargin"
    value: plugin.qfLifted ? plugin.liftedMargin : plugin.scaleHome
    when: !!plugin.qfScale
    restoreMode: Binding.RestoreNone
  }
  Binding {
    target: plugin.qfCompass ? plugin.qfCompass.anchors : null
    property: "bottomMargin"
    value: plugin.qfLifted ? plugin.compassMargin : plugin.compassHome
    when: !!plugin.qfCompass
    restoreMode: Binding.RestoreNone
  }
  // プラグインをオフにしたり入れ直したりしたとき
  Component.onDestruction: {
    try { if (qfScale) qfScale.anchors.bottomMargin = scaleHome; } catch (e) {}
    try { if (qfCompass) qfCompass.anchors.bottomMargin = compassHome; } catch (e1) {}
  }
  // 縮尺には objectName が無いので、方位のボタンと同じ入れ物の中から、縮尺だけが持つプロパティで探す
  function findScaleBar() {
    try {
      var kids = qfCompass && qfCompass.parent ? qfCompass.parent.children : [];
      for (var i = 0; i < kids.length; i++)
        if (kids[i].lineWidth !== undefined && kids[i].mapSettings !== undefined) return kids[i];
    } catch (e) { log("Looking for the scale bar failed: " + e); }
    return null;
  }
  function findQfItems() {
    try { if (!qfForm) qfForm = iface.findItemByObjectName("featureForm"); } catch (e) {}
    try { if (!qfLocation) qfLocation = iface.findItemByObjectName("locationToolbar"); } catch (e1) {}
    try { if (!qfCompass) qfCompass = iface.findItemByObjectName("compassButton"); } catch (e2) {}
    if (!qfScale) qfScale = findScaleBar();
    if (!qfCompass || !qfScale) log("Band: compassButton=" + (qfCompass ? "found" : "none") + " scale bar=" + (qfScale ? "found" : "none"));
    if (!qfForm || !qfLocation) log("Band: featureForm=" + (qfForm ? "found" : "none") + " locationToolbar=" + (qfLocation ? "found" : "none"));
  }

  // ---- レイヤ名の帯(#34、v1.48) ----
  // 種別の一覧と同じく地図の入れ物の子にする。現在地ボタンの左、画面の一番下に置き、
  // QField の縮尺と方位のボタンは帯の上に動かす(v1.51。縮尺が見つからなければ、今までどおり縮尺の上に置く)。地物の一覧が出ている間は、横持ちなら残りの幅に縮め、縦持ちなら一覧の上に移す
  // 帯のボタンのペンのタップ。QField のボタンはペンに反応しないので、受けて同じ動作にする(v1.13)
  component PenTap: TapHandler {
    enabled: !layerPopup.visible   // 一覧が開いている間は、一覧の側(bandCatcher)で受ける
    acceptedDevices: PointerDevice.Stylus
    gesturePolicy: TapHandler.WithinBounds
    grabPermissions: PointerHandler.CanTakeOverFromAnything
    onTapped: { plugin.markPenButton(); parent.clicked(); }
  }

  Rectangle {
    id: bar
    parent: plugin.mapContainer
    z: 1002
    readonly property real pw: parent ? parent.width : 400
    readonly property real ph: parent ? parent.height : 600
    readonly property bool formShown: !!(plugin.qfForm && plugin.qfForm.visible && plugin.qfForm.state !== "Hidden" && plugin.qfForm.width > 0 && plugin.qfForm.height > 0)
    readonly property bool formSide: formShown && pw > ph       // 右に出ている
    readonly property bool formBelow: formShown && !formSide    // 下に出ている
    // QField の画面下の情報(測位など)の上端。現在地ボタンと縮尺の入れ物の高さがそれに合わせて変わる
    readonly property real mapBottom: plugin.qfLocation && plugin.qfLocation.parent ? plugin.qfLocation.parent.height : ph - plugin.bottomSafeMargin
    readonly property real rightLimit: formSide ? pw - plugin.qfForm.width - 6
                                      : pw - plugin.rightSafeMargin - (formBelow ? 8 : 60)
    readonly property real bottomGap: plugin.qfScale ? 4 : 46   // 4 は現在地ボタンの下の余白と同じ
    x: 8 + plugin.leftSafeMargin
    y: (formBelow ? Math.min(ph - plugin.qfForm.height - 6, mapBottom - bottomGap) : mapBottom - bottomGap) - height
    width: Math.max(0, Math.min(rightLimit - x, 560))
    height: 52
    // 地物の一覧が画面いっぱいのときは出さない
    visible: plugin.barOn && !plugin.vtPanelOpen && !plugin.qfEditMode && width >= 200 && y > plugin.topSafeMargin + 60
    radius: 10
    color: "#ee222222"
    border.color: "#50565c"
    border.width: 1

    function describe() {
      return Math.round(x) + "," + Math.round(y) + " " + Math.round(width) + "x" + Math.round(height) + " in " + Math.round(pw) + "x" + Math.round(ph) +
             " visible=" + visible + " list=" + (formSide ? "side w=" + Math.round(plugin.qfForm.width) : formBelow ? "below h=" + Math.round(plugin.qfForm.height) : "none") +
             " mapBottom=" + Math.round(mapBottom);
    }
    onXChanged: barLogTimer.restart()
    onYChanged: barLogTimer.restart()
    onWidthChanged: barLogTimer.restart()
    onVisibleChanged: barLogTimer.restart()
    Timer { id: barLogTimer; interval: 400; onTriggered: if (plugin.barOn) plugin.log("Band: " + bar.describe()) }

    // ボタンの間を押したとき、下の地図に渡さない
    MouseArea { anchors.fill: parent }
    TapHandler {
      enabled: !layerPopup.visible
      acceptedDevices: PointerDevice.Stylus
      gesturePolicy: TapHandler.WithinBounds
      grabPermissions: PointerHandler.CanTakeOverFromAnything
    }

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 2
      anchors.rightMargin: 2
      spacing: 2

      // 頂点を置いて描いている間は 確定・1つ戻る・破棄 に替える(#19)
      QfToolButton {
        id: confirmButton
        visible: plugin.drawingVertices
        iconSource: Qt.resolvedUrl("icon-confirm.svg")
        // 頂点が足りないあいだはグレー
        iconColor: plugin.vertexCount >= plugin.vertexMin ? "white" : "#808080"
        bgcolor: plugin.vertexCount >= plugin.vertexMin ? Theme.mainColor : "#444444"
        round: true
        onClicked: plugin.commitVertices()
        // QField のボタンはペンに反応しないので、ペンのタップを受けて同じ動作にする(v1.13)
        PenTap {}
      }
      QfToolButton {
        id: undoButton
        visible: plugin.drawingVertices
        iconSource: Qt.resolvedUrl("icon-undo.svg")
        iconColor: "white"
        bgcolor: "#444444"
        round: true
        onClicked: plugin.undoVertex()
        // QField のボタンはペンに反応しないので、ペンのタップを受けて同じ動作にする(v1.13)
        PenTap {}
      }
      QfToolButton {
        id: discardButton
        visible: plugin.drawingVertices
        iconSource: Qt.resolvedUrl("icon-discard.svg")
        iconColor: "white"
        bgcolor: "#444444"
        round: true
        onClicked: plugin.discardVertices()
        // QField のボタンはペンに反応しないので、ペンのタップを受けて同じ動作にする(v1.13)
        PenTap {}
      }

      // 描く。絵は今のレイヤの形
      QfToolButton {
        id: drawButton
        visible: !plugin.drawingVertices
        iconSource: Qt.resolvedUrl("icon-" + plugin.lastDrawMode + ".svg")
        iconColor: "white"
        bgcolor: plugin.mode !== "" && plugin.mode !== "select" ? Theme.mainColor : "#444444"
        round: true
        onClicked: plugin.toggleMode(plugin.lastDrawMode)
        // QField のボタンはペンに反応しないので、ペンのタップを受けて同じ動作にする(v1.13)
        PenTap {}
      }
      // 範囲選択。長押しで対象レイヤの設定
      QfToolButton {
        id: selectButton
        visible: !plugin.drawingVertices
        iconSource: Qt.resolvedUrl("icon-select.svg")
        iconColor: "white"
        bgcolor: plugin.mode === "select" ? Theme.mainColor : "#444444"
        round: true
        onClicked: plugin.toggleMode("select")
        onPressAndHold: plugin.openSettings("select")
        // QField のボタンはペンに反応しないので、ペンのタップと長押しを受けて同じ動作にする(v1.13)
        PenTap { onLongPressed: { plugin.markPenButton(); parent.pressAndHold(); } }
      }

      // Vertex Tuner(v1.49)。入っているときだけ出し、ツールバーの Vertex Tuner のボタンを押したことにする。
      // 横持ちで地物の一覧が出るとツールバーのボタンが隠れるため、範囲選択からそのまま開けるように帯にも置く
      QfToolButton {
        id: vtBarButton
        visible: !plugin.drawingVertices && !!plugin.vtButton
        iconSource: plugin.vtButton ? plugin.vtButton.iconSource : ""
        iconColor: "white"
        bgcolor: "#444444"
        round: true
        onClicked: plugin.openVertexTuner()
        PenTap {}
      }

      // 今のレイヤ名。タップで一覧を開く。描いている途中は変えられない
      Button {
        id: layerButton
        enabled: !plugin.drawingVertices
        Layout.fillWidth: true
        Layout.fillHeight: true
        topInset: 0; bottomInset: 0; leftInset: 0; rightInset: 0
        padding: 0
        leftPadding: 8
        rightPadding: 8
        focusPolicy: Qt.NoFocus
        background: Rectangle { radius: 8; color: layerButton.down ? "#555555" : "transparent" }
        contentItem: RowLayout {
          spacing: 8
          Image {
            source: Qt.resolvedUrl("icon-" + plugin.barKind + ".svg")
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            // 幅の狭い画面では名前を優先する(形は描くボタンの絵でもわかる)
            visible: plugin.barName !== "" && layerButton.width >= 170
          }
          Text {
            Layout.fillWidth: true
            text: plugin.barLabel
            color: "white"
            font.pixelSize: 16
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
          }
          Text { visible: !plugin.drawingVertices; text: "\u25BC"; color: "white"; font.pixelSize: 12 }
        }
        onClicked: plugin.layerTap()
        // QField のボタンはペンに反応しないので、ペンのタップを受けて同じ動作にする(v1.13)
        PenTap {}
      }

      // レイヤの設定
      QfToolButton {
        id: settingsButton
        visible: !plugin.drawingVertices
        iconSource: Qt.resolvedUrl("icon-settings.svg")
        iconColor: "white"
        bgcolor: "transparent"
        round: true
        onClicked: plugin.openSettings("layer")
        // QField のボタンはペンに反応しないので、ペンのタップを受けて同じ動作にする(v1.13)
        PenTap {}
      }
    }
  }

  // ---- レイヤの一覧(帯の幅で上に開く、v1.48) ----
  // modal にして、開いている間は後ろの地図を操作できないようにする。外を押すと閉じる
  Popup {
    id: layerPopup
    parent: plugin.mainWindow.contentItem
    modal: true
    dim: false
    padding: 6
    // 下の余白を帯の上まで広げ、一覧が開いている間の帯のタップを bandCatcher で受ける(v1.49)
    readonly property real bandArea: bar.height + 4
    bottomPadding: 6 + bandArea
    property var entries: []
    property real maxHeight: 300
    function place() {
      var q = bar.mapToItem(parent, 0, 0);
      x = q.x;
      width = bar.width;
      maxHeight = Math.max(120, q.y - plugin.topSafeMargin - 12);
      y = Qt.binding(function() { return q.y + bar.height - layerPopup.height; });
    }
    onAboutToShow: place()
    // 今のレイヤが見える位置から始める(横持ちの iPhone では全部は入らない)
    onOpened: {
      for (var i = 0; i < entries.length; i++)
        if (entries[i].name === plugin.barName && entries[i].kind === plugin.barKind) { layerView.positionViewAtIndex(i, ListView.Contain); break; }
    }
    height: Math.min(layerView.contentHeight + 12, maxHeight) + bandArea
    onVisibleChanged: if (!visible) plugin.layerListClosedAt = Date.now()
    background: Item {
      Rectangle { anchors.fill: parent; anchors.bottomMargin: layerPopup.bandArea; radius: 10; color: "#f0222222"; border.color: "#50565c" }
    }
    contentItem: Item {
      // 帯の上。どこを押しても一覧を閉じる
      MouseArea {
        id: bandCatcher
        x: -6
        y: parent.height + 6 + 4
        width: layerPopup.width
        height: bar.height
        onClicked: layerPopup.close()
        TapHandler {
          acceptedDevices: PointerDevice.Stylus
          gesturePolicy: TapHandler.WithinBounds
          grabPermissions: PointerHandler.CanTakeOverFromAnything
          onTapped: { plugin.markPenButton(); layerPopup.close(); }
        }
      }
      ListView {
        id: layerView
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: layerPopup.entries.length
        footer: Label {
          width: ListView.view ? ListView.view.width : 0
          padding: 6
          wrapMode: Text.WordWrap
          color: "#bbbbbb"
          font.pixelSize: 12
          text: plugin.tl("ここに無いレイヤは、帯の右端の設定で「隠す」を変えると出ます。", "To list another layer, change \"Hide\" in the layer settings (right end of the band).")
        }
        delegate: Column {
          id: row
          width: ListView.view.width
          property var entry: layerPopup.entries[index] || ({ kind: "point", name: "", label: "", markup: false })
          property bool current: entry.name === plugin.barName && entry.kind === plugin.barKind
          // 見出し(マークアップ / 地図レイヤ)
          Rectangle {
            width: parent.width
            height: 28
            color: "#444444"
            visible: index === 0 || layerPopup.entries[index - 1].markup !== row.entry.markup
            Text {
              anchors.centerIn: parent
              text: row.entry.markup ? plugin.tl("マークアップ", "Markups") : plugin.tl("地図レイヤ", "Map layers")
              color: "#dddddd"
              font.pixelSize: 13
              font.bold: true
            }
          }
          ItemDelegate {
            id: rowButton
            width: parent.width
            height: 44
            topInset: 0; bottomInset: 0
            background: Rectangle { radius: 6; color: rowButton.down ? "#666666" : row.current ? "#555555" : "transparent" }
            contentItem: RowLayout {
              spacing: 10
              Image {
                source: Qt.resolvedUrl("icon-" + row.entry.kind + ".svg")
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
              }
              Text {
                Layout.fillWidth: true
                text: row.entry.label
                color: "white"
                font.pixelSize: 16
                font.bold: row.current
                elide: Text.ElideRight
              }
            }
            onClicked: plugin.pickLayer(row.entry)
          }
        }
      }
    }
  }
  // 画面の向きや地物の一覧が変わって帯が動いたら、レイヤの一覧は閉じる
  Connections {
    target: bar
    function onYChanged() { layerPopup.close(); }
    function onWidthChanged() { layerPopup.close(); }
  }

  // m: "layer"(レイヤの設定) / "select"(範囲選択の対象)
  function openSettings(m) {
    refreshLanguage();
    ensureLoaded();
    settingsDialog.editMode = m;
    settingsDialog.open();
  }

  // ---- 設定ダイアログ(レイヤ / 範囲選択) ----
  Dialog {
    id: settingsDialog
    parent: plugin.mainWindow.contentItem
    modal: true
    anchors.centerIn: parent
    width: Math.min(parent ? parent.width - 40 : 400, 460)
    title: editMode === "select" ? plugin.tl("範囲選択の設定", "Select settings") : plugin.tl("レイヤの設定", "Layer settings")
    standardButtons: Dialog.Ok | Dialog.Cancel

    property string editMode: "layer"
    property var entries: []
    property var entry: layerCombo.currentIndex >= 0 && layerCombo.currentIndex < entries.length ? entries[layerCombo.currentIndex] : null
    property var fieldList: []

    // 選んだレイヤの、種別の選択肢(隠す・種別なし・値マップのあるフィールド)と描き方を今の設定に合わせる
    function refreshLayer(i) {
      var e = i >= 0 && i < entries.length ? entries[i] : null;
      fieldList = [];
      if (!e) return;
      if (e.kind !== "point") drawCombo.currentIndex = plugin.cfg[e.kind].draw === "vertex" ? 1 : 0;
      if (e.markup) return;
      var layer = plugin.layerByName(e.name);
      var maps = plugin.scanValueMaps(layer);
      var list = [];
      for (var f in maps) list.push(f);
      var order = plugin.fieldNames(layer);
      list.sort(function(a, b) { return order.indexOf(a) - order.indexOf(b); });
      fieldList = list;
      fieldCombo.model = [plugin.tl("隠す(一覧に出さない)", "Hide (not in the list)"), plugin.tl("(種別なし)", "(No type)")].concat(list);
      var st = plugin.layerSetting(e.name);
      var k = st.indexOf("field:") === 0 ? list.indexOf(st.substring(6)) : -1;
      // 覚えたフィールドが無くなっていたら「種別なし」にする
      fieldCombo.currentIndex = st === "hide" ? 0 : k >= 0 ? k + 2 : 1;
    }

    property var allLayerNames: []

    onAboutToShow: {
      if (editMode === "select") {
        var sc = plugin.cfg.select;
        targetCombo.currentIndex = sc.target === "layer" ? 1 : 0;
        allLayerNames = plugin.vectorLayerNames();
        selLayerCombo.model = [plugin.tl("(選んでください)", "(Choose)")].concat(allLayerNames.map(function(n) { return plugin.entryLabel("", n); }));
        var si = allLayerNames.indexOf(sc.layer);
        selLayerCombo.currentIndex = si >= 0 ? si + 1 : 0;
        return;
      }
      // 今のレイヤを選んだ状態で開く
      entries = plugin.layerEntries(true);
      layerCombo.model = entries.map(function(e) { return e.markup ? plugin.tl("マークアップ: ", "Markups: ") + e.label : e.label; });
      var li = 0;
      for (var i = 0; i < entries.length; i++) if (entries[i].name === plugin.barName && entries[i].kind === plugin.barKind) { li = i; break; }
      layerCombo.currentIndex = entries.length > 0 ? li : -1;
      refreshLayer(layerCombo.currentIndex);
    }

    onAccepted: {
      if (editMode === "select") {
        var sc = plugin.cfg.select;
        sc.target = targetCombo.currentIndex === 1 ? "layer" : "output";
        sc.layer = selLayerCombo.currentIndex > 0 ? allLayerNames[selLayerCombo.currentIndex - 1] : "";
        plugin.log("Settings changed (select): target=" + (sc.target === "output" ? "output (" + plugin.modeName(plugin.lastDrawMode) + ")" : (sc.layer || "not selected")));
        plugin.saveCfg("select");
        // OK で範囲選択をオンにする(すでにオンなら何もしない)
        if (plugin.selectLayer() && plugin.mode !== "select") Qt.callLater(function() { plugin.toggleMode("select"); });
        plugin.syncPalette();
        return;
      }
      var e = entry;
      if (!e) return;
      if (e.kind !== "point") plugin.cfg[e.kind].draw = drawCombo.currentIndex === 1 ? "vertex" : "free";
      if (!e.markup) {
        var fi = fieldCombo.currentIndex;
        plugin.saveLayerSetting(e.name, fi === 0 ? "hide" : fi >= 2 ? "field:" + fieldList[fi - 2] : "none");
        if (fi === 0) {
          // 「隠す」のレイヤは出力先にしない。今の出力先なら外して止める
          var c = plugin.cfg[e.kind];
          if (c.layer === e.name) {
            c.layer = "";
            c.field = "";
            if (plugin.mode === e.kind) { plugin.mode = ""; plugin.clearVertices(); }
          }
          plugin.saveCfg(e.kind);
          plugin.syncPalette();
          plugin.toast(plugin.tl("レイヤの一覧に出しません: ", "Hidden from the layer list: ") + e.name);
          return;
        }
      }
      // OK でそのレイヤを出力先にして、描けるようにする
      plugin.chooseLayer(e.kind, e.name);
      plugin.mode = "";
      Qt.callLater(function() { plugin.toggleMode(e.kind); });
    }

    ColumnLayout {
      anchors.fill: parent
      spacing: 8

      // 範囲選択の設定
      Label { visible: settingsDialog.editMode === "select"; text: plugin.tl("対象レイヤ", "Target layer") }
      ComboBox {
        id: targetCombo
        visible: settingsDialog.editMode === "select"
        Layout.fillWidth: true
        model: [plugin.tl("出力先レイヤ(最後に使ったポイント/ライン/ポリゴン)", "Output layer (last used Point/Line/Polygon)"),
                plugin.tl("レイヤを選ぶ", "Choose a layer")]
      }
      ComboBox {
        id: selLayerCombo
        visible: settingsDialog.editMode === "select" && targetCombo.currentIndex === 1
        Layout.fillWidth: true
      }

      // レイヤの設定
      Label { visible: settingsDialog.editMode === "layer"; text: plugin.tl("レイヤ", "Layer") }
      ComboBox {
        id: layerCombo
        visible: settingsDialog.editMode === "layer"
        Layout.fillWidth: true
        onActivated: settingsDialog.refreshLayer(currentIndex)
      }
      Label {
        visible: settingsDialog.editMode === "layer" && settingsDialog.entries.length === 0
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        color: "red"
        text: plugin.tl("描けるレイヤがありません。", "No layer to draw on in this project.")
      }

      Label { visible: fieldCombo.visible; text: plugin.tl("種別フィールド(値マップ)", "Type field (Value Map)") }
      ComboBox {
        id: fieldCombo
        visible: settingsDialog.editMode === "layer" && !!settingsDialog.entry && !settingsDialog.entry.markup
        Layout.fillWidth: true
      }

      // 描き方(ライン/ポリゴン、#19)。形ごとに覚える
      Label { visible: drawCombo.visible; text: plugin.tl("描き方", "Drawing") }
      ComboBox {
        id: drawCombo
        visible: settingsDialog.editMode === "layer" && !!settingsDialog.entry && settingsDialog.entry.kind !== "point"
        Layout.fillWidth: true
        model: [plugin.tl("フリーハンド", "Freehand"), plugin.tl("頂点を置く", "Place vertices")]
      }

    }
  }

  // ---- 共通の設定ダイアログ(ツールバーのボタンの長押し) ----
  Dialog {
    id: commonDialog
    parent: plugin.mainWindow.contentItem
    modal: true
    anchors.centerIn: parent
    width: Math.min(parent ? parent.width - 40 : 400, 460)
    title: (firstRun ? plugin.tl("Pen Sketch へようこそ", "Welcome to Pen Sketch") : plugin.tl("Pen Sketch 共通の設定", "Pen Sketch settings")) + " (v1.52)"
    standardButtons: Dialog.Ok | Dialog.Cancel

    property bool firstRun: false   // 初めて使うときに出した場合 true

    onAboutToShow: {
      penCheck.checked = plugin.inputModeSet && plugin.inputMode === "pen";
      styleCombo.currentIndex = plugin.symbolStyle === "both" ? 1 : (plugin.symbolStyle === "icon" ? 2 : 0);
    }
    onAccepted: {
      var st = ["text", "both", "icon"][styleCombo.currentIndex] || "text";
      if (plugin.symbolStyle !== st) {
        var hadSymbols = plugin.showSymbols;
        plugin.symbolStyle = st;
        plugin.storeSetGlobal("symbolStyle", st);
        plugin.log("Common settings changed: type buttons=" + plugin.symbolStyleName(st));
        // 絵を読むかが変わったら読み直す。絵と文字・絵だけの切り替えは表示だけ直す
        if (plugin.mode !== "" && plugin.mode !== "select") {
          if (hadSymbols !== plugin.showSymbols) plugin.reloadTypes(plugin.mode);
          plugin.syncPalette();
        }
      }
      var v = penCheck.checked ? "pen" : "finger";
      plugin.inputMode = v;
      plugin.inputModeSet = true;
      plugin.storeSetGlobal("usePen", penCheck.checked ? "true" : "false");
      plugin.log("Common settings changed: input=" + plugin.inputModeName(v) + " -> finger drawing=" + (plugin.fingerAllowed ? "yes" : "no"));
      // 初回の設定が済んだら、そのままオンにする
      if (firstRun) Qt.callLater(function() { plugin.powerOn(); });
      firstRun = false;
    }
    onRejected: firstRun = false

    // 初回の設定画面と共通の設定は同じ画面。設定項目は firstRun で出し分けない
    // (今後足す項目も、そのまま初回にも出る)。初回だけ違うのは、題名・案内文・リセットボタン
    ColumnLayout {
      anchors.fill: parent
      spacing: 8

      Label {
        visible: commonDialog.firstRun
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: plugin.tl("はじめに、設定を確認してください。あとからペンのボタンの長押しで変えられます。",
                       "First, check the settings. You can change them later by long-pressing the pen button.")
      }
      // 入力方法(#14)。オフ(初期値)は指でも描ける。オンはペンだけで描き、指は地図の操作
      CheckBox {
        id: penCheck
        Layout.fillWidth: true
        text: plugin.tl("ペンを使用する", "Use a pen")
      }
      Label {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        wrapMode: Text.WordWrap
        font.pixelSize: 12
        opacity: 0.8
        text: plugin.tl("オンにすると、ペンだけで描きます。指は地図の移動と拡大に使います。",
                       "When on, only the pen draws. Use your fingers to pan and zoom the map.")
      }
      // 種別ボタンの表示(v1.46、以前は「種別ボタンに絵を出す」のチェック)
      Label { text: plugin.tl("種別ボタンの表示", "Type buttons") }
      ComboBox {
        id: styleCombo
        Layout.fillWidth: true
        model: [plugin.tl("文字だけ", "Text only"), plugin.tl("絵と文字", "Symbol and text"), plugin.tl("絵だけ", "Symbol only")]
      }
      // 補足は折り返して表示する(チェックボックスの文字は折り返せず、スマートフォンで切れるため)
      Label {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        wrapMode: Text.WordWrap
        font.pixelSize: 12
        opacity: 0.8
        visible: styleCombo.currentIndex > 0
        text: plugin.tl("絵は凡例のシンボルを使います。凡例で出力先レイヤを開いておいてください。" + (styleCombo.currentIndex === 2 ? "絵の無い種別があるときは、絵と文字で表示します。" : ""),
                       "Symbols come from the legend. Expand the output layer in the legend." + (styleCombo.currentIndex === 2 ? " If a type has no symbol, buttons show symbol and text." : ""))
      }
      Button {
        text: plugin.tl("入力方法をリセット(初回の設定画面に戻す)", "Reset input method (show the first-run screen)")
        Layout.fillWidth: true
        visible: !commonDialog.firstRun   // 初回は戻す先が無いので出さない
        onClicked: {
          plugin.inputModeSet = false;
          plugin.inputMode = "finger";
          plugin.storeSetGlobal("usePen", "");
          plugin.log("Input method reset");
          if (plugin.barOn) plugin.powerOff("input method reset");
          commonDialog.reject();
        }
      }
      Button {
        text: plugin.tl("デバッグログ", "Debug log")
        Layout.fillWidth: true
        onClicked: { commonDialog.close(); debugDialog.open(); }
      }
    }
  }

  // ---- デバッグログ表示 ----
  Dialog {
    id: debugDialog
    parent: plugin.mainWindow.contentItem
    modal: true
    anchors.centerIn: parent
    width: parent ? parent.width - 30 : 400
    height: parent ? parent.height - 80 : 500
    title: plugin.tl("デバッグログ", "Debug log")
    standardButtons: Dialog.Close

    onAboutToShow: logArea.text = plugin.envHeader() + "\n" + plugin.logLines.join("\n")

    ColumnLayout {
      anchors.fill: parent
      spacing: 6

      ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        TextArea {
          id: logArea
          readOnly: true
          selectByMouse: true
          wrapMode: TextEdit.WrapAnywhere
          font.pixelSize: 11
        }
      }
      RowLayout {
        Layout.fillWidth: true
        Button {
          text: plugin.tl("全てコピー", "Copy all")
          Layout.fillWidth: true
          onClicked: { logArea.selectAll(); logArea.copy(); logArea.deselect(); plugin.toast(plugin.tl("コピーしました", "Copied")); }
        }
        Button {
          text: plugin.tl("消去", "Clear")
          Layout.fillWidth: true
          onClicked: { plugin.logLines = []; logArea.text = ""; }
        }
      }
    }
  }

  Component.onCompleted: {
    iface.addItemToPluginsToolbar(menuButton);
    attachStateMachine();
    log("Pen Sketch v1.52 loaded");
    log("Left safe-area margin: " + leftSafeMargin + " (sceneLeftMargin=" + safe(function() { return mainWindow.sceneLeftMargin; }) + ")");
    refreshLanguage();
    initStore();
    loadGlobal();
    findQfItems();   // 前のプラグインが上げたままの縮尺と方位があれば、ここで戻る(v1.52)
  }
}
