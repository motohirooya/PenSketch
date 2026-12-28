// ============================================================
// 名称: Vertex Tuner (頂点調整)
// Author: motohirooya
// Version: 2.25
// 対象: QField (iOS 最新版、iPad で確認)
//
// 概要:
//   QField で選択中のライン・ポリゴンの頂点を調整する。2 つのモードがある。
//   挿入: すべての頂点を通る
//   ベジェ曲線(求心 Catmull-Rom を三次ベジェに変換)に置き換える。
//   QGIS 標準のスムージング(Chaikin)と違い、元の頂点は動かさず、
//   頂点の間に曲線上の点を足すだけ。丸み(0〜200%)で曲がり方を調整できる。
//   間引きモードでは、手書きの線のように多い頂点を減らす(曲線にはしない)。
//   間引いてから挿入モードにかけると、少ない頂点を通るなめらかな曲線になる。
//   移動モードでは、頂点をドラッグして動かす(v2.8)。
//   変形モードでは、選択した地物全体の重心を基準に拡大縮小・回転する(v2.18)。
//
// 使い方:
//   1. QField の 設定 → プラグイン →「URLからプラグインをインストール」で
//      vertex-tuner.zip の URL を入れる
//   2. 地物を選択(複数選択。同じレイヤの地物だけ)
//   3. ツールバーの Vertex Tuner のボタンを押すと画面下にパネルが出て、地図に曲線が
//      プレビューされる。上部のタブで「挿入」「間引き」「編集」を選び、値を決めて(編集は頂点を動かして)「実行」
//      (もう一度押すと閉じる)
//   4. ボタン長押し、または設定画面の「ログ」でログを開く(不具合の報告用)
//   書き換えは QField の「元に戻す」で戻せる
//
// 前提:
//   ライン / ポリゴンレイヤ(Multi・Z・M 可)。編集可能であること。ポイントは編集の「移動」だけ(v2.9.1)。
//   QField 4.4 のマークアップ(手書きメモ)も選択すれば調整できる(v2.11)。QField の「元に戻す」では戻せない。
//   Z と M は頂点の間を直線的に補間する。
//
// 履歴:
//   2026-12-11 v1.0 デバッグ版(v0.1)の結果から通常版にした
//                    (書き換えは FeatureModel の save、選択は複数選択から取る)
//   2026-12-11 v1.1 張力(0〜1)を丸み(0〜200%、初期値 150%)に変更。
//                    張力 0 でも角を取るだけに見えたため、より大胆に曲げられるようにした
//   2026-12-11 v1.2 設定を画面下のパネルにし、地図の上に曲線をプレビューする
//                    (変更後の線と頂点は青。地図はパネルを出したまま動かせる)
//   2026-12-11 v1.3 丸みのスライダーを触りやすくした(帯のどこでも反応、−/+ ボタン)
//   2026-12-11 v1.4 プレビューの曲線をマゼンタ(白い縁付き)にした
//   2026-12-11 v1.5 頂点の間引き(Douglas-Peucker、幅は画面の px)を追加。
//                    間引いてから曲線にする。スライダーを部品(BigSlider)にした
//   2026-12-11 v1.6 挿入モードと間引きモードを分けた(パネル上部で切り替え。
//                    挿入は間引かずに曲線化、間引きは頂点を減らすだけ)
//   2026-12-11 v1.7 間引きの幅に 0 を戻した(元の形と頂点を確かめる用。実行しても変わらない)
//   2026-12-11 v1.8 プレビューの点を、挿入でも変更後の頂点にした(両モードで意味をそろえた)
//   2026-12-11 v1.9 プレビューを青にした。元の線は QField の選択表示(赤系)で見えるので灰色の線はやめた
//   2026-12-11 v2.0 名前を Vertex Tuner(頂点調整)に変更(設定は引き継がない)。
//                    プレビュー中は QField の選択の色を半透明の灰色にし、青い線が見えるようにする。
//                    頂点の点の白い縁をやめ、小さくした
//   2026-12-11 v2.1 アイコンを変更(頂点のある鋭角の線と、なめらかな線)
//   2026-12-12 v2.2 プレビューを軽くした(WKT をパネルを開いたときに 1 回だけ取る)
//   2026-12-12 v2.3 パネルのボタンと分割数を自作のボタンにし、ペンで押せるようにした
//   2026-12-12 v2.4 プレビューを軽くした(文字列を作らずに計算、スライダーの間はまとめて計算、点を四角に)
//   2026-12-12 v2.5 挿入と間引きでパネルの大きさが変わらないようにした
//   2026-12-12 v2.6 挿入に「最小間隔」(足す点どうしの最小の間隔、画面の px)を追加。丸みの説明文を削除
//   2026-12-12 v2.7 選択の色が灰色のまま残ることがあったのを直した
//   2026-12-12 v2.8 「移動」モードを追加(#22)。頂点をドラッグして動かし、同じ位置の頂点は一緒に動く。
//                    パネルを開いたら Pen Sketch のツールをオフにする(ドラッグを取られるため。閉じても戻さない)。
//                    1区間の分割数をスライダーにした(デバッグ版で地図の移動・ドラッグ・保存位置を実機確認)
//   2026-12-12 v2.9 「移動」を「編集」にし、中で移動・追加・削除を選ぶ。追加は中間点をタップかドラッグ、
//                    削除は頂点をタップ。スナップ(なし / 表示レイヤ / 同一レイヤ)を追加。
//                    パネル上部の「挿入・間引き・編集」をタブにした(デバッグ版で追加・削除・スナップ・タブを実機確認。
//                    地物が多いときの重さと、CRS が違うレイヤへのスナップは未確認)
//   2026-12-12 v2.9.1 ポイントにも使えるようにした(編集の「移動」だけ。ほかはグレー)
//   2026-12-12 v2.9.2 ログの文を英語の固定文にした(画面の言葉は今までどおり日英)
//   2026-12-12 v2.9.3 地図を回転しているとプレビューと頂点のドラッグがずれたのを直した(#25)
//   2026-12-12 v2.9.4 ログの先頭に OS・QField の版・画面の大きさなどを出す(#26)
//   2026-12-14 v2.9.5 ログの「全てコピー」のあと選択を外す(Pen Sketch とそろえた)
//   2026-12-18 v2.15 Pen Sketch のツールをオンにすると、このパネルを閉じる(Pen Sketch v1.44 が vertexTunerPanelClose を呼ぶ)
//   2026-12-18 v2.16 QField の編集モード中はボタンをグレーにして開かない。編集モードに入ったらパネルを閉じる
//   2026-12-18 v2.17 コードの整理(使っていない関数を消し、同じ関数を1つにまとめた。動きは同じ)
//   2026-12-25 v2.18 「変形」タブを追加(#31)。選択した地物をまとめて拡大縮小・回転する。基準は選択した地物全体の重心
//   2026-12-25 v2.19 編集で、QField の地物の一覧のパネルの上を押しても、下に隠れた頂点をつかまない(Pen Sketch #33 と同じ)
//   2026-12-25 v2.20 変形で、選択した地物をドラッグしてまとめて動かせる(地物から離れたところは今までどおり地図の操作)
//   2026-12-26 v2.24 「↶ 1つ戻る」をどのタブでも使える共通のボタンにした(スライダー・移動も1回分ずつ戻る)。
//                    変形のリセットは外した。「ログ」は題名の右に移した。実行のログの数字を直した
//   2026-12-28 v2.25 タブの並びを 挿入・間引き・変形・編集 にした
//   2026-12-26 v2.23 仮確定のあとに挿入・間引きへ移ったら、丸み 0%・間引き 0px(形を変えない値)から始める
//   2026-12-26 v2.22 タブを移るとき、そのタブで値を動かした・変形したなら、その形を仮確定して次のタブの元にする。
//                    保存は「実行」のときだけ(開いたときと形が変わった地物だけ)。仮確定は編集の「↶ 1つ戻る」で戻せる
//   2026-12-26 v2.21 パネルの開閉を Pen Sketch に知らせる(Pen Sketch v1.49 以降は、開いている間はレイヤ名の帯を隠す)
//   2026-12-17 v2.14 マークアップを書き換えたあと、古い形の選択(残像)を消し、新しい形で選び直す(デバッグ版 v2.14〜v2.14.1 で実機確認)
//   2026-12-17 v2.13 間引きの幅を 1px 以下は 0.2px 刻みにした(0, 0.2, 0.4 … 1, 2, 3 … 20)
//   2026-12-17 v2.12.2 レイヤの CRS がプロジェクトと違うとき、間引きの幅と最小間隔をレイヤの単位に直す
//                    (投影座標のプロジェクトで地理座標のマークアップを間引くと 2 点になった。実機ログ)
//   2026-12-16 v2.12.1 マークアップは WGS84 として座標を変換する(仮のレイヤの CRS が空だった。投影座標のプロジェクトでずれないように)
//   2026-12-16 v2.12 コードの整理(「実行」のループを1つにし、形の読み書きだけをレイヤとマークアップで分けた。動きは同じ)
//   2026-12-16 v2.11 QField 4.4 のマークアップも調整できるようにした(デバッグ版 v2.10〜v2.10.2 で実機確認)。
//                    形はマークアップのコレクションから読み、replaceItem で保存する。QField の「元に戻す」では戻せない
//
// 注意:
//   - 同じ地物に 2 回かけると、足した点も頂点として扱うため点が増える
//   - 実機で分かった注意点は getSelection / replaceGeometry の説明に書いた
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
    property var logLines: []
    property bool isJa: true

    // ---- 言語 ----------------------------------------------------
    // QField の言語は起動後に変わってもプラグインは読み直されないので、
    // ボタンを押すたびに読み直す
    function refreshLang() {
        var lang = "";
        try { lang = settings.value("customLanguage", ""); } catch (e) { lang = ""; }
        if (!lang) { try { lang = Qt.uiLanguage; } catch (e2) { lang = ""; } }
        if (!lang) { try { lang = Qt.locale().name; } catch (e3) { lang = "ja"; } }
        isJa = String(lang).toLowerCase().indexOf("ja") === 0;
    }
    function tl(ja, en) { return isJa ? ja : en; }

    // ---- ログ ----------------------------------------------------
    function log(msg) {
        var d = new Date();
        var ts = ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2) + ":" +
                 ("0" + d.getSeconds()).slice(-2) + "." + ("00" + d.getMilliseconds()).slice(-3);
        var line = ts + " " + msg;
        logLines.push(line);
        if (logLines.length > 400) logLines.splice(0, logLines.length - 400);
        try { iface.logMessage("[VertexTuner] " + msg); } catch (e) {}
    }
    // ログの先頭に毎回付ける端末と QField の情報(#26、v2.9.4)。英語の固定文。取れない値は "n/a"。
    // 機種名と OS の版は QField・Qt から取れないので、画面の大きさ・倍率・安全領域で代わりにする。
    // Qfield は QField 4.x の org.qfield.core のシングルトン(4.4.1 のソースで確認、実機未確認)。
    function envHeader() {
        function g(fn) { try { var v = fn(); return (v === undefined || v === null || v === "") ? "n/a" : String(v); } catch (e) { return "n/a"; } }
        var rev = g(function() { return Qfield.gitRevision.substr(0, 7); });
        return [
            "--- Vertex Tuner v2.25 ---",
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
    function safe(fn) { try { var v = fn(); return v === undefined ? "undefined" : v; } catch (e) { return "n/a(" + e + ")"; } }

    // ---- 設定の保存 ----------------------------------------------
    property var store: null
    function initStore() {
        try {
            store = Qt.createQmlObject("import QtQuick\nimport QtCore\nSettings { category: \"VertexTuner\" }", plugin);
        } catch (e) { store = null; log("Settings creation failed: " + e); }
    }
    function getVal(k, def) {
        if (!store) return def;
        var v = store.value("global_" + k, def);
        var n = Number(v);
        return isNaN(n) ? def : n;
    }
    function setVal(k, v) { if (store) { store.setValue("global_" + k, v); store.sync(); } }

    // ============================================================
    // ここから純粋な JS(node で検証する部分)  BEGIN-PURE
    // ============================================================

    // WKT を { type, dims, body } に分ける。dims は "" / "Z" / "M" / "ZM"
    // body は入れ子の配列で、葉は座標の数値配列 [x, y, (z), (m)]
    function parseWkt(wkt) {
        var s = String(wkt).trim();
        var m = s.match(/^([A-Za-z]+)\s*(ZM|Z|M)?\s*(\(.*\))\s*$/);
        if (!m) return null;
        var type = m[1].toUpperCase();
        var dims = m[2] ? m[2].toUpperCase() : "";
        var t = type.match(/^(.*?)(ZM|Z|M)$/);
        if (!m[2] && t && /^(POINT|MULTIPOINT|LINESTRING|MULTILINESTRING|POLYGON|MULTIPOLYGON)$/.test(t[1])) { type = t[1]; dims = t[2]; }
        var str = m[3], pos = 0;
        function parseList() {
            // str[pos] === "("
            pos++;
            var items = [];
            while (pos < str.length) {
                while (str[pos] === " ") pos++;
                if (str[pos] === "(") {
                    items.push(parseList());
                } else {
                    var end = pos;
                    while (end < str.length && str[end] !== "," && str[end] !== ")") end++;
                    var nums = str.substring(pos, end).trim().split(/\s+/).map(Number);
                    items.push(nums);
                    pos = end;
                }
                while (str[pos] === " ") pos++;
                if (str[pos] === ",") { pos++; continue; }
                if (str[pos] === ")") { pos++; break; }
            }
            return items;
        }
        var body = parseList();
        // MULTIPOINT (1 2, 3 4) の形は MULTIPOINT ((1 2), (3 4)) にそろえる(v2.9.1)
        if (type === "MULTIPOINT" && body.length > 0 && typeof body[0][0] === "number") body = body.map(function (q) { return [q]; });
        return { type: type, dims: dims, body: body };
    }

    function fmtNum(v) {
        if (!isFinite(v)) return String(v);
        var r = Math.round(v * 1e9) / 1e9;   // 不要な桁を落とす
        return String(r);
    }
    function buildWkt(g) {
        function ring(pts) { return "(" + pts.map(function (p) { return p.map(fmtNum).join(" "); }).join(", ") + ")"; }
        function nest(list, depth) {
            if (depth === 0) return ring(list);
            return "(" + list.map(function (x) { return nest(x, depth - 1); }).join(", ") + ")";
        }
        var depth = { POINT: 0, MULTIPOINT: 1, LINESTRING: 0, POLYGON: 1, MULTILINESTRING: 1, MULTIPOLYGON: 2 }[g.type];
        return g.type + (g.dims ? " " + g.dims : "") + " " + nest(g.body, depth);
    }

    function samePt(a, b) { return a[0] === b[0] && a[1] === b[1]; }
    // 線が閉じているか(始点と終点が同じ)
    function isClosed(r) { return r.length > 3 && samePt(r[0], r[r.length - 1]); }

    // QField 4.4 のマークアップは、形が GEOMETRYCOLLECTION に 1 つ入った形で出てくる
    // (QField のソース qfmarkupcollection.cpp で確認)。中身だけを取り出す(v2.11)。
    // 1 つだけ入っていなければ、そのまま返す。
    function isCollectionWkt(wkt) { return /^\s*GEOMETRYCOLLECTION/i.test(String(wkt)); }
    function unwrapCollection(wkt) {
        var s = String(wkt).trim();
        var m = s.match(/^GEOMETRYCOLLECTION\s*(ZM|Z|M)?\s*\((.*)\)\s*$/i);
        if (!m) return s;
        var inner = m[2].trim(), depth = 0;
        for (var i = 0; i < inner.length; i++) {
            var ch = inner[i];
            if (ch === "(") depth++;
            else if (ch === ")") depth--;
            else if (ch === "," && depth === 0) return s;   // 2 つ以上入っている
        }
        return inner;
    }
    function wrapCollection(wkt) { return "GEOMETRYCOLLECTION (" + wkt + ")"; }

    // 頂点を通る三次ベジェ曲線の点列を返す。
    //   pts: 座標配列の配列(3 次元目以降は直線補間)
    //   closed: 閉じた輪か(最後の点は最初の点と同じ前提)
    //   roundness: 頂点での接線の長さの倍率。1 = 求心 Catmull-Rom、0 = 元の折れ線、
    //              1 より大きいと大胆に膨らむ(2 を超えると波打ちやすい)
    //   n: 1 区間あたりの分割数(minSp があるときは上限)
    //   minSp: 足す点どうしの最小間隔(地図単位。0 以下なら使わない)。区間の長さ / minSp まで
    //          分割数を減らす。足す点だけを調整し、元の頂点は減らさない(v2.6)
    // 元の頂点は計算せずにそのまま入れるので、位置は変わらない。
    function smoothPath(pts, closed, roundness, n, minSp) {
        var p = [];
        for (var i = 0; i < pts.length; i++) {
            if (p.length === 0 || !samePt(p[p.length - 1], pts[i])) p.push(pts[i].slice());
        }
        if (closed && p.length > 1 && samePt(p[0], p[p.length - 1])) p.pop();
        var L = p.length;
        if (L < 3 || roundness <= 0) return pts.map(function (q) { return q.slice(); });
        var dim = p[0].length;
        function reflect(a, b) { var r = []; for (var d = 0; d < dim; d++) r.push(2 * a[d] - b[d]); return r; }
        function get(k) {
            if (closed) return p[((k % L) + L) % L];
            if (k < 0) return reflect(p[0], p[1]);
            if (k >= L) return reflect(p[L - 1], p[L - 2]);
            return p[k];
        }
        function knot(a, b) {
            var dx = b[0] - a[0], dy = b[1] - a[1];
            return Math.max(Math.sqrt(Math.sqrt(dx * dx + dy * dy)), 1e-12);
        }
        var s = roundness;
        var segs = closed ? L : L - 1;
        var out = [];
        for (var sg = 0; sg < segs; sg++) {
            var p0 = get(sg - 1), p1 = get(sg), p2 = get(sg + 1), p3 = get(sg + 2);
            var t01 = knot(p0, p1), t12 = knot(p1, p2), t23 = knot(p2, p3);
            var c1 = [], c2 = [];
            for (var d = 0; d < 2; d++) {
                var m1 = (p1[d] - p0[d]) / t01 - (p2[d] - p0[d]) / (t01 + t12) + (p2[d] - p1[d]) / t12;
                var m2 = (p2[d] - p1[d]) / t12 - (p3[d] - p1[d]) / (t12 + t23) + (p3[d] - p2[d]) / t23;
                c1.push(p1[d] + s * t12 * m1 / 3);
                c2.push(p2[d] - s * t12 * m2 / 3);
            }
            out.push(p1.slice());
            var segN = n;
            if (minSp > 0) {
                // 曲線の長さは、弦と制御点の折れ線の長さの平均で近似する
                function dist(a, b) { return Math.sqrt((b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1])); }
                var len = (dist(p1, p2) + dist(p1, c1) + dist(c1, c2) + dist(c2, p2)) / 2;
                segN = Math.max(1, Math.min(n, Math.floor(len / minSp)));
            }
            for (var k = 1; k < segN; k++) {
                var t = k / segN, u = 1 - t;
                var b0 = u * u * u, b1 = 3 * u * u * t, b2 = 3 * u * t * t, b3 = t * t * t;
                var q = [b0 * p1[0] + b1 * c1[0] + b2 * c2[0] + b3 * p2[0],
                         b0 * p1[1] + b1 * c1[1] + b2 * c2[1] + b3 * p2[1]];
                for (var e = 2; e < dim; e++) q.push(p1[e] + (p2[e] - p1[e]) * t);
                out.push(q);
            }
        }
        out.push(closed ? p[0].slice() : p[L - 1].slice());
        return out;
    }

    // 頂点を間引く(Douglas-Peucker)。tol は地図単位。0 以下なら何もしない。
    // 始点・終点は必ず残す。閉じた輪は始点から最も遠い点で 2 つに分けて間引き、
    // 3 点未満になるときは元のまま返す。3 次元目以降(Z/M)は残った頂点の値をそのまま使う。
    function simplifyPath(pts, closed, tol) {
        if (!(tol > 0) || pts.length < 3) return pts;
        function segDist(q, a, b) {
            var dx = b[0] - a[0], dy = b[1] - a[1];
            var l2 = dx * dx + dy * dy;
            var t = l2 > 0 ? ((q[0] - a[0]) * dx + (q[1] - a[1]) * dy) / l2 : 0;
            t = Math.max(0, Math.min(1, t));
            var ex = a[0] + t * dx - q[0], ey = a[1] + t * dy - q[1];
            return Math.sqrt(ex * ex + ey * ey);
        }
        function dp(arr) {
            var keep = []; for (var i = 0; i < arr.length; i++) keep.push(false);
            keep[0] = keep[arr.length - 1] = true;
            var stack = [[0, arr.length - 1]];
            while (stack.length) {
                var se = stack.pop(), s0 = se[0], e0 = se[1], best = -1, bd = tol;
                for (var k = s0 + 1; k < e0; k++) {
                    var d = segDist(arr[k], arr[s0], arr[e0]);
                    if (d > bd) { bd = d; best = k; }
                }
                if (best >= 0) { keep[best] = true; stack.push([s0, best]); stack.push([best, e0]); }
            }
            return arr.filter(function (q, i) { return keep[i]; });
        }
        if (!closed) return dp(pts);
        var ring = pts.slice(0, pts.length - 1);
        if (ring.length < 4) return pts;
        var far = 1, fd = -1;
        for (var i = 1; i < ring.length; i++) {
            var dx = ring[i][0] - ring[0][0], dy = ring[i][1] - ring[0][1], d = dx * dx + dy * dy;
            if (d > fd) { fd = d; far = i; }
        }
        var a = dp(ring.slice(0, far + 1));
        var b = dp(ring.slice(far).concat([ring[0]]));
        var out = a.concat(b.slice(1));          // 最後は始点に戻る
        return out.length >= 4 ? out : pts;
    }

    // 解析済みのジオメトリ({ type, dims, body })の各線・各輪に fn(点列, 閉じているか) をかけ、
    // 新しいジオメトリを返す。対象外の型なら null。元の g は変えない。
    // プレビューでは WKT の文字列を作らず、これを直接使う(v2.4。文字列の作成と解析が重かった)。
    function mapRings(g, fn) {
        if (!g) return null;
        var body;
        if (g.type === "LINESTRING") body = fn(g.body, isClosed(g.body));
        else if (g.type === "MULTILINESTRING") body = g.body.map(function (r) { return fn(r, isClosed(r)); });
        else if (g.type === "POLYGON") body = g.body.map(function (r) { return fn(r, true); });
        else if (g.type === "MULTIPOLYGON") body = g.body.map(function (pl) { return pl.map(function (r) { return fn(r, true); }); });
        else return null;
        return { type: g.type, dims: g.dims, body: body };
    }
    function thinGeom(g, tol) { return mapRings(g, function (r, c) { return simplifyPath(r, c, tol); }); }
    function smoothGeom(g, roundness, n, minSp) { return mapRings(g, function (r, c) { return smoothPath(r, c, roundness, n, minSp); }); }
    // 線・輪ごとの点列の一覧
    function pathsOfGeom(g) {
        if (!g) return [];
        if (g.type === "LINESTRING") return [g.body];
        if (g.type === "MULTILINESTRING" || g.type === "POLYGON") return g.body;
        if (g.type === "MULTIPOLYGON") { var out = []; g.body.forEach(function (p) { p.forEach(function (r) { out.push(r); }); }); return out; }
        return [];
    }

    // ジオメトリ全体の頂点を間引いた WKT を返す。対象外の型なら null
    function thinWkt(wkt, tol) {
        var g = thinGeom(parseWkt(wkt), tol);
        return g ? buildWkt(g) : null;
    }

    // ジオメトリ全体を曲線化する。対象外の型なら null
    function smoothWkt(wkt, roundness, n, minSp) {
        var g = smoothGeom(parseWkt(wkt), roundness, n, minSp);
        return g ? buildWkt(g) : null;
    }

    // 線・輪ごとの { path: 点列, closed: 閉じているか } の一覧(点列は g の中の配列そのもの)
    function pathsInfo(g) {
        if (!g) return [];
        // ポイントは 1 点の点列として扱う(移動だけに使う。v2.9.1)
        if (g.type === "POINT") return [{ path: g.body, closed: false }];
        if (g.type === "MULTIPOINT") return g.body.map(function (r) { return { path: r, closed: false }; });
        if (g.type === "LINESTRING") return [{ path: g.body, closed: isClosed(g.body) }];
        if (g.type === "MULTILINESTRING") return g.body.map(function (r) { return { path: r, closed: isClosed(r) }; });
        if (g.type === "POLYGON") return g.body.map(function (r) { return { path: r, closed: true }; });
        if (g.type === "MULTIPOLYGON") {
            var out = [];
            g.body.forEach(function (p) { p.forEach(function (r) { out.push({ path: r, closed: true }); }); });
            return out;
        }
        return [];
    }
    // 移動モード: 同じ位置の頂点をひとまとめにする(ポリゴンの始点と終点、
    // 選択中の別の地物との共有点)。戻り値は [{ x, y, refs: [{ gi, q, path, closed }] }]。
    // q は geoms の中の座標配列そのものなので、動かすと geoms も変わる(v2.8)
    function buildVertexGroups(geoms) {
        var groups = [], index = {};
        for (var gi = 0; gi < geoms.length; gi++) {
            var infos = pathsInfo(geoms[gi]);
            for (var r = 0; r < infos.length; r++) {
                var path = infos[r].path;
                for (var k = 0; k < path.length; k++) {
                    var q = path[k];
                    var key = q[0] + "," + q[1];
                    var g = index[key];
                    if (g === undefined) { g = index[key] = groups.length; groups.push({ x: q[0], y: q[1], refs: [] }); }
                    groups[g].refs.push({ gi: gi, q: q, path: path, closed: infos[r].closed });
                }
            }
        }
        return groups;
    }
    // まとめた頂点を (x, y) に動かす。Z と M はそのまま
    function moveGroup(group, x, y) {
        group.x = x; group.y = y;
        for (var i = 0; i < group.refs.length; i++) { group.refs[i].q[0] = x; group.refs[i].q[1] = y; }
    }
    // 辺の中間点の一覧(v2.9、頂点の追加用)。選択中の地物どうしで共有している辺は 1 つにまとめる。
    // 戻り値 [{ a, b: 辺の両端(座標配列そのもの), segs: [{ gi, path, k }] }](k は辺の始まりの番号)
    function buildMidpoints(geoms) {
        var mids = [], index = {};
        for (var gi = 0; gi < geoms.length; gi++) {
            var infos = pathsInfo(geoms[gi]);
            for (var r = 0; r < infos.length; r++) {
                var path = infos[r].path;
                for (var k = 0; k + 1 < path.length; k++) {
                    var a = path[k], b = path[k + 1];
                    if (samePt(a, b)) continue;
                    var ka = a[0] + "," + a[1], kb = b[0] + "," + b[1];
                    var key = ka < kb ? ka + "|" + kb : kb + "|" + ka;
                    var m = index[key];
                    if (m === undefined) { m = index[key] = mids.length; mids.push({ a: a, b: b, segs: [] }); }
                    mids[m].segs.push({ gi: gi, path: path, k: k });
                }
            }
        }
        return mids;
    }
    // 中間点に頂点を足す。位置は (x, y)、Z と M は辺の両端の平均。共有している辺には全部に足す
    function insertAtMid(mid, x, y) {
        var segs = mid.segs.slice().sort(function (s, t) { return t.k - s.k; });   // 同じ線では後ろから足す
        for (var i = 0; i < segs.length; i++) {
            var s = segs[i], a = s.path[s.k], b = s.path[s.k + 1];
            var q = [x, y];
            for (var e = 2; e < a.length; e++) q.push((a[e] + b[e]) / 2);
            s.path.splice(s.k + 1, 0, q);
        }
    }
    // まとめた頂点を消す(v2.9)。線は 2 点、閉じた輪は 3 点(閉じる点を除く)より少なくなるなら
    // 何もせず false。輪の始点を消したときは、新しい始点で閉じ直す
    function deleteGroup(group) {
        var byPath = [];
        group.refs.forEach(function (ref) {
            var e = null;
            for (var i = 0; i < byPath.length; i++) if (byPath[i].path === ref.path) e = byPath[i];
            if (!e) { e = { path: ref.path, closed: ref.closed, qs: [] }; byPath.push(e); }
            e.qs.push(ref.q);
        });
        var plans = [];
        for (var i = 0; i < byPath.length; i++) {
            var e = byPath[i], p = e.path, n = p.length, del = {}, cnt = 0;
            for (var k = 0; k < n; k++) {
                if (e.qs.indexOf(p[k]) < 0) continue;
                var kk = e.closed && k === n - 1 ? 0 : k;
                if (!del[kk]) { del[kk] = true; cnt++; }
            }
            if (e.closed) { if ((n - 1) - cnt < 3) return false; }
            else if (n - cnt < 2) return false;
            plans.push({ e: e, del: del });
        }
        plans.forEach(function (pl) {
            var p = pl.e.path, n = p.length, out = [];
            var last = pl.e.closed ? n - 1 : n;
            for (var k = 0; k < last; k++) if (!pl.del[k]) out.push(p[k]);
            if (pl.e.closed) out.push(out[0].slice());
            p.length = 0;
            for (var j = 0; j < out.length; j++) p.push(out[j]);
        });
        return true;
    }
    // WKT を解析した body から、点列(数値配列の配列)をすべて取り出す(スナップの相手用。型は問わない)
    function collectPaths(body) {
        var out = [];
        function isPt(a) { return a.length > 0 && typeof a[0] === "number"; }
        function walk(node) {
            if (!node || node.length === 0) return;
            if (isPt(node)) { out.push([node]); return; }
            if (isPt(node[0])) { out.push(node); return; }
            for (var i = 0; i < node.length; i++) walk(node[i]);
        }
        walk(body);
        return out;
    }
    // スナップ先を探す(画面座標)。verts: [[x, y]]、segs: [[ax, ay, bx, by]]。
    // 頂点を優先し、なければ辺。戻り値 { kind: "v"|"s", i, t } または null
    function findSnap(x, y, verts, segs, r) {
        var vi = nearestIndex(verts, x, y, r);
        if (vi >= 0) return { kind: "v", i: vi, t: 0 };
        var best = null, bd = r * r;
        for (var i = 0; i < segs.length; i++) {
            var s = segs[i], dx = s[2] - s[0], dy = s[3] - s[1], l2 = dx * dx + dy * dy;
            var t = l2 > 0 ? ((x - s[0]) * dx + (y - s[1]) * dy) / l2 : 0;
            t = Math.max(0, Math.min(1, t));
            var ex = s[0] + t * dx - x, ey = s[1] + t * dy - y, d = ex * ex + ey * ey;
            if (d <= bd) { bd = d; best = { kind: "s", i: i, t: t }; }
        }
        return best;
    }
    // 点の一覧 pts([x, y] の配列)のうち (x, y) に一番近く、距離 r 以内のものの番号。無ければ -1
    function nearestIndex(pts, x, y, r) {
        var best = -1, bd = r * r;
        for (var i = 0; i < pts.length; i++) {
            var dx = pts[i][0] - x, dy = pts[i][1] - y, d = dx * dx + dy * dy;
            if (d <= bd) { bd = d; best = i; }
        }
        return best;
    }

    function countVertices(wkt) {
        var m = String(wkt).match(/-?[\d.eE+-]+(\s+-?[\d.eE+-]+)+/g);
        return m ? m.length : 0;
    }
    // ============================================================
    // ---- 変形(拡大縮小・回転、v2.18、#31) ----
    // 選択した地物全体の重心。toXY(座標配列) で計算に使う座標(プロジェクトCRS)に直す。
    // QGIS の重心と同じく、いちばん高い次元だけで求める:
    // ポリゴンがあれば面積の重心(穴は引く)、なければ線の長さの重心、なければ点の平均
    function geomsCentroid(geoms, toXY) {
        toXY = toXY || function (q) { return q; };
        var A = 0, ax = 0, ay = 0, L = 0, lx = 0, ly = 0, n = 0, px = 0, py = 0;
        function ringArea(r) {
            var pts = r.map(toXY), a = 0, cx = 0, cy = 0;
            var ox = pts[0][0], oy = pts[0][1];   // 桁落ちを防ぐため最初の点を原点にする
            for (var i = 0; i + 1 < pts.length; i++) {
                var x0 = pts[i][0] - ox, y0 = pts[i][1] - oy, x1 = pts[i + 1][0] - ox, y1 = pts[i + 1][1] - oy;
                var c = x0 * y1 - x1 * y0;
                a += c; cx += (x0 + x1) * c; cy += (y0 + y1) * c;
            }
            a /= 2;
            if (a === 0) return null;
            return { a: Math.abs(a), x: ox + cx / (6 * a), y: oy + cy / (6 * a) };
        }
        function addPoly(rings) {
            rings.forEach(function (r, k) {
                var c = ringArea(r);
                if (!c) return;
                var w = k === 0 ? c.a : -c.a;   // 1つめが外側、あとは穴
                A += w; ax += w * c.x; ay += w * c.y;
            });
        }
        function addLine(r) {
            var pts = r.map(toXY);
            for (var i = 0; i + 1 < pts.length; i++) {
                var dx = pts[i + 1][0] - pts[i][0], dy = pts[i + 1][1] - pts[i][1], d = Math.sqrt(dx * dx + dy * dy);
                L += d; lx += d * (pts[i][0] + pts[i + 1][0]) / 2; ly += d * (pts[i][1] + pts[i + 1][1]) / 2;
            }
        }
        function addPt(q) { var p = toXY(q); n++; px += p[0]; py += p[1]; }
        geoms.forEach(function (g) {
            if (!g) return;
            if (g.type === "POLYGON") addPoly(g.body);
            else if (g.type === "MULTIPOLYGON") g.body.forEach(addPoly);
            else if (g.type === "LINESTRING") addLine(g.body);
            else if (g.type === "MULTILINESTRING") g.body.forEach(addLine);
            else if (g.type === "POINT") addPt(g.body[0]);
            else if (g.type === "MULTIPOINT") g.body.forEach(function (r) { addPt(r[0]); });
        });
        if (A > 0) return [ax / A, ay / A];
        if (L > 0) return [lx / L, ly / L];
        if (n > 0) return [px / n, py / n];
        return null;
    }
    // 1点を中心 c で s 倍し、deg 度だけ時計回りに回す(地図の上が北のとき見た目で時計回り)
    function xformXY(p, c, s, deg) {
        var t = deg * Math.PI / 180, cs = Math.cos(t), sn = Math.sin(t);
        var dx = p[0] - c[0], dy = p[1] - c[1];
        return [c[0] + s * (dx * cs + dy * sn), c[1] + s * (-dx * sn + dy * cs)];
    }
    // geoms を写して変形したものを返す(元は変えない)。Z・M はそのまま。
    // toP: 地物の座標 → 計算の座標、toL: その逆(CRS が同じなら省いてよい)
    // off: 最後に足す平行移動 [dx, dy](計算の座標、v2.20。省けば 0)
    function xformGeoms(geoms, c, s, deg, toP, toL, off) {
        var out = JSON.parse(JSON.stringify(geoms));
        out.forEach(function (g) {
            pathsInfo(g).forEach(function (info) {
                info.path.forEach(function (q) {
                    var p = toP ? toP(q) : q;
                    var r = xformXY(p, c, s, deg);
                    if (off) r = [r[0] + off[0], r[1] + off[1]];
                    var l = toL ? toL(r) : r;
                    q[0] = l[0]; q[1] = l[1];
                });
            });
        });
        return out;
    }
    // 画面上の点 (x, y) が、画面座標の形の上か(v2.20)。paths: [{ pts: [[x,y]...], poly: ポリゴンの輪か }]。
    // 線・点は r 以内、ポリゴンは中(偶奇)か辺から r 以内
    function hitShapes(paths, x, y, r) {
        var inside = false;
        for (var i = 0; i < paths.length; i++) {
            var pts = paths[i].pts;
            if (pts.length === 1) {
                var ddx = pts[0][0] - x, ddy = pts[0][1] - y;
                if (ddx * ddx + ddy * ddy <= r * r) return true;
                continue;
            }
            for (var k = 0; k + 1 < pts.length; k++) {
                var a = pts[k], b = pts[k + 1];
                var vx = b[0] - a[0], vy = b[1] - a[1], L = vx * vx + vy * vy;
                var t = L > 0 ? Math.max(0, Math.min(1, ((x - a[0]) * vx + (y - a[1]) * vy) / L)) : 0;
                var ex = a[0] + t * vx - x, ey = a[1] + t * vy - y;
                if (ex * ex + ey * ey <= r * r) return true;
                if (paths[i].poly && ((a[1] > y) !== (b[1] > y)) && x < a[0] + (y - a[1]) * vx / vy) inside = !inside;
            }
        }
        return inside;
    }
    // END-PURE
    // ============================================================

    // ---- 選択中の地物を取る --------------------------------------
    // QField の複数選択(地物を長押し)を使う。featureForm.model の
    // selectedFeatures / selectedLayer で取れた(v0.1 デバッグ版のログで確認)。
    // 複数選択にしていないと selectedCount は 0 で、focusedFeature も空だった。
    function getSelection() {
        var ff = null;
        try { ff = iface.findItemByObjectName("featureForm"); } catch (e) { log("featureForm lookup failed: " + e); }
        if (!ff) { log("featureForm not found"); return null; }
        var model = null, sel = null;
        try { model = ff.model; } catch (e1) {}
        try { sel = ff.selection; } catch (e2) {}
        try {
            if (model && model.selectedCount > 0 && model.selectedLayer) {
                var list = [];
                for (var i = 0; i < model.selectedFeatures.length; i++) list.push(model.selectedFeatures[i]);
                if (list.length > 0) return { layer: model.selectedLayer, features: list };
            }
        } catch (e3) { log("selectedFeatures exception: " + e3); }
        // 地物のフォームを開いているときの 1 件(実機未確認)
        try {
            if (sel && sel.focusedLayer && sel.focusedFeature) return { layer: sel.focusedLayer, features: [sel.focusedFeature] };
        } catch (e4) { log("focusedFeature exception: " + e4); }
        log("No selection: state=" + safe(function () { return ff.state; }) +
            " multiSelection=" + safe(function () { return ff.multiSelection; }) +
            " selectedCount=" + safe(function () { return model.selectedCount; }));
        return null;
    }

    // マークアップの GEOMETRYCOLLECTION は中身だけにする(v2.11)
    function rawWkt(f) {
        try { return f.geometry.asWkt(); } catch (e) {}
        return "";
    }
    // QField の地物の一覧(選択)を空にして閉じる(Pen Sketch の resetFeatureForm と同じ手順、v2.14)
    function closeFeatureList(why) {
        var ff = null, model = null;
        try { ff = iface.findItemByObjectName("featureForm"); model = ff ? ff.model : null; } catch (e) {}
        if (!ff || !model) { log("Closing list (" + why + "): featureForm not found"); return; }
        try { model.clearSelection(); } catch (e1) { log("clearSelection failed: " + e1); }
        try { ff.multiSelection = false; } catch (e2) { log("multiSelection=false failed: " + e2); }
        try { model.clear(); } catch (e3) { log("model.clear failed: " + e3); }
        try { ff.state = "Hidden"; } catch (e4) { log("state=Hidden failed: " + e4); }
        log("Closing list (" + why + "): state=" + safe(function () { return ff.state; }) + " count=" + safe(function () { return model.count; }));
    }
    // 作り直した仮のレイヤで、書き換えたマークアップを選び直す(v2.14、実機で確認)。
    // 仮のレイヤは items の順(uuid の順)に地物を足すので、地物 ID は items の何番目か + 1 になるはず
    // (QField のソース qfmarkupcollection.cpp と memory プロバイダから推定)。v2.14.1 デバッグ版のログで合っていた。
    function reselectMarkups(col, uuids) {
        var ff = null, model = null;
        try { ff = iface.findItemByObjectName("featureForm"); model = ff ? ff.model : null; } catch (e) {}
        if (!ff || !model || uuids.length === 0) return;
        try {
            var its = col.items, ids = [];
            for (var i = 0; i < its.length; i++) if (uuids.indexOf(its[i].uuid) >= 0) ids.push(i + 1);
            // 仮のレイヤを取る(コレクションを丸ごと一覧に入れて 1 件選ぶ。Pen Sketch v1.42 と同じ方法)
            model.setFeatures(col);
            var vl = null;
            if (model.rowCount() > 0) { model.clearSelection(); model.toggleSelectedItem(0); vl = model.selectedLayer; model.clearSelection(); }
            if (!vl) { closeFeatureList("reselect: no layer"); log("Reselect: layer not found"); return; }
            model.setFeatures(vl, "$id IN (" + ids.join(",") + ")");
            var n = model.rowCount();
            log("Reselect: ids=" + ids.join(",") + " rows=" + n);
            if (n === 0) { closeFeatureList("reselect: 0 rows"); return; }
            ff.state = "FeatureList";
            ff.multiSelection = true;
            model.clearSelection();
            for (var k = 0; k < n; k++) model.toggleSelectedItem(k);
            log("Reselect: selected " + safe(function () { return model.selectedCount; }) + " / check " +
                safe(function () { return countVertices(unwrapCollection(model.selectedFeatures[0].geometry.asWkt())); }) + " vertices");
        } catch (e2) { log("Reselect exception: " + e2); closeFeatureList("reselect failed"); }
    }
    function geomWkt(f) { return unwrapCollection(rawWkt(f)); }
    // 地物の座標系。マークアップの仮のレイヤは CRS が空(authid "")だった(v2.10 / Pen Sketch v1.42 の実機ログ)。
    // マークアップの形は WGS84 で持っている(QField のソース)ので、WGS84 として扱う(v2.12.1)。
    function layerCrs(layer) {
        if (isMarkupLayer(layer)) { try { return CoordinateReferenceSystemUtils.wgs84Crs(); } catch (e) { log("wgs84Crs exception: " + e); } }
        return layer.crs;
    }
    function isMarkupLayer(layer) {
        return safe(function () { return layer.customProperty("QField/is_markup_collection"); }) === true;
    }

    // ---- 地物のジオメトリを書き換える ----------------------------
    // QgsVectorLayer の changeGeometry / updateFeature は QField から呼べない。
    // FeatureModel に地物を入れ、ジオメトリを差し替えて save() すると書き換わり、
    // 地物 ID はそのまま。QField の「元に戻す」でも戻せた(v0.1 デバッグ版で確認)。
    // 元の形が GEOMETRYCOLLECTION なら、包み直して保存する(マークアップ以外の GeometryCollection 用。v2.11)。
    function replaceGeometry(layer, feature, newWkt) {
        var fm = null;
        if (isCollectionWkt(rawWkt(feature))) {
            newWkt = wrapCollection(newWkt);
            log("  wrapped as collection: " + newWkt.substring(0, 60));
        }
        try {
            var geom = GeometryUtils.createGeometryFromWkt(newWkt);
            fm = Qt.createQmlObject("import QtQuick\nimport org.qfield\nFeatureModel {}", plugin);
            fm.currentLayer = layer;
            fm.feature = feature;
            var f = fm.feature;
            f.geometry = geom;
            fm.feature = f;
            var ok = fm.save();
            fm.destroy();
            if (!ok) log("  save returned false");
            return ok === true;
        } catch (e) {
            log("  rewrite exception: " + e);
            try { if (fm) fm.destroy(); } catch (e2) {}
            return false;
        }
    }

    // ---- マークアップのコレクション(v2.11) ----
    // 地図で選ぶと、コレクションは仮のレイヤ(memory)として出てくる。そこへ保存すると成功(commitChanges=true)を
    // 返すのに、マークアップは変わらなかった(v2.10 デバッグ版の実機ログ)。そこで replaceItem で直接書き換える
    // (v2.10.1 で実機確認)。
    // 仮のレイヤの名前は「Markups: コレクション名」。
    function markupCollectionFor(layer) {
        var ln = String(safe(function () { return layer.name; }));
        var cols = [];
        try { var cs = markupManager.collections; for (var i = 0; i < cs.length; i++) cols.push(cs[i]); }
        catch (e) { log("markupManager.collections exception: " + e); return null; }
        for (var j = 0; j < cols.length; j++) {
            var nm = String(safe(function () { return cols[j].name; }));
            if (ln === nm || ln.length > nm.length && ln.substring(ln.length - nm.length - 2) === ": " + nm) return cols[j];
        }
        log("No collection matched layer " + ln + " (collections " + cols.length + ")");
        return cols.length === 1 ? cols[0] : null;
    }
    // 形を比べるための正規化(座標を丸めた WKT)
    function normWkt(w) { var g = parseWkt(unwrapCollection(w)); return g ? buildWkt(g) : String(w); }
    function itemWkt(it) { try { return it.geometry.asWkt(); } catch (e) { return ""; } }
    function findMarkupItem(col, wkt) {
        var target = normWkt(wkt);
        try {
            var its = col.items;
            for (var i = 0; i < its.length; i++) if (normWkt(itemWkt(its[i])) === target) return its[i];
        } catch (e) { log("items exception: " + e); }
        return null;
    }
    // QField の選択の地物(と仮のレイヤ)は、書き換えたあとも古い形のままだった(v2.10.1 デバッグ版の実機)。
    // そこで「レイヤ名|地物ID」→ 項目の uuid を覚えておき、次に開いたときはコレクションの今の形を使う(v2.10.2 デバッグ版で実機確認)。
    // プロジェクトを開き直すと仮のレイヤは今の中身から作り直されるので、形で探し直せる。
    property var markupUuidMap: ({})
    function markupKeyOf(layer, f) { return safe(function () { return layer.name; }) + "|" + safe(function () { return f.id; }); }
    // 選択の地物ごとに、マークアップの項目(uuid と今の形)を探して s に入れる。見つからない地物は null
    function attachMarkupItems(s) {
        var col = markupCollectionFor(s.layer);
        s.markupCol = col;
        s.markupItems = [];
        for (var i = 0; i < s.features.length; i++) {
            var f = s.features[i], key = markupKeyOf(s.layer, f), it = null, how = "";
            if (col && markupUuidMap[key]) { it = markupItemByUuid(col, markupUuidMap[key]); how = "remembered"; }
            if (col && !it) { it = findMarkupItem(col, rawWkt(f)); how = "by shape"; }
            if (it) markupUuidMap[key] = it.uuid;
            s.markupItems.push(it ? { uuid: it.uuid, label: it.label, description: it.description, color: it.color, wkt: unwrapCollection(itemWkt(it)) } : null);
            log("  [" + i + "] markup item " + (it ? it.uuid + " (" + how + ", " + countVertices(unwrapCollection(itemWkt(it))) + " vertices)" : "not found"));
        }
    }
    function markupItemByUuid(col, uuid) {
        try { var its = col.items; for (var i = 0; i < its.length; i++) if (its[i].uuid === uuid) return its[i]; } catch (e) {}
        return null;
    }

    // ---- 書き換え先(v2.12) ----
    // 「実行」で形を読み書きする相手。read(i) は i 番目の地物の今の形(WKT、無ければ null)、
    // write(i, wkt) は保存して成否を返す。begin / end は前後の処理。
    // レイヤ: 編集を始め、FeatureModel で書き換えて、最後に確定する(QField の「元に戻す」で戻せる)。
    // s: 実行する選択 { layer, features }(パネルを閉じると previewSel は空になるので、run が受け取ったものを使う)
    function layerTarget(s) {
        var layer = s.layer, feats = s.features;
        return {
            begin: function () { log("startEditing=" + safe(function () { return layer.startEditing(); })); },
            read: function (i) { return geomWkt(feats[i]); },
            write: function (i, wkt) {
                var ok = replaceGeometry(layer, feats[i], wkt);
                if (ok) log("[" + i + "] id=" + safe(function () { return feats[i].id; }));
                return ok;
            },
            end: function () {
                var c = safe(function () { return layer.commitChanges(); });
                log("commitChanges=" + c);
                if (c !== true) {
                    log("commitErrors=" + safe(function () { return layer.commitErrors(); }));
                    safe(function () { return layer.rollBack(); });
                }
                safe(function () { layer.triggerRepaint(); return true; });
            }
        };
    }
    // マークアップ: コレクションの中身を読み、replaceItem だけで保存する(v2.11 の実機で確認した方法。
    // 仮のレイヤへの保存はマークアップに届かなかった)。QField の「元に戻す」では戻せない。
    function markupTarget(s) {
        if (!s.markupCol) attachMarkupItems(s);
        var last = null;   // 最後に書き換えた項目(仮のレイヤの作り直しに使う)
        var uuids = [];    // 書き換えた項目(作り直したあと選び直す、v2.14.1)
        return {
            begin: function () {},
            read: function (i) { return s.markupItems[i] ? s.markupItems[i].wkt : null; },
            write: function (i, wkt) {
                var it = s.markupItems[i];
                if (!it || !s.markupCol) return false;
                var ni = s.markupCol.createItem(it.label, it.description, GeometryUtils.createGeometryFromWkt(wkt), it.color);
                // 第3引数 false: 仮のレイヤは作り直さない(QField の選択が消えたレイヤを指したままにならないように)
                s.markupCol.replaceItem(it.uuid, ni, false);
                var chk = markupItemByUuid(s.markupCol, it.uuid);
                log("[" + i + "] replaceItem " + it.uuid + " -> " + (chk ? countVertices(unwrapCollection(itemWkt(chk))) + " vertices" : "item gone"));
                it.wkt = wkt;   // パネルを閉じずに続けたとき用
                if (chk) { last = { uuid: it.uuid, item: ni }; uuids.push(it.uuid); }
                return !!chk;
            },
            // 残像を消す(v2.14)。QField の選択は仮のレイヤの古い形を描き続ける。
            // 先に地物の一覧(選択)を閉じてから、replaceItem の第3引数 true で仮のレイヤを作り直す。
            // 一覧を閉じずに作り直すと、消えたレイヤを指して QField が落ちるおそれがある(Pen Sketch v1.42 の実機)。
            end: function () {
                if (!last) return;
                closeFeatureList("after markup rewrite");
                try {
                    s.markupCol.replaceItem(last.uuid, last.item, true);
                    log("Markup layer rebuilt (count=" + safe(function () { return s.markupCol.count; }) + ")");
                } catch (e) { log("Markup layer rebuild exception: " + e); return; }
                reselectMarkups(s.markupCol, uuids);
            }
        };
    }

    // roundness は % (0〜200)
    // sel はパネルを開いたときの選択(無ければ今の選択を取る)
    // tol は間引きの幅(地図単位、0 = 間引かない)
    // 1 本分の処理。挿入: 頂点を通るベジェ曲線にする / 間引き: 頂点を減らすだけ
    // tol: 間引きの幅、minSp: 挿入で足す点の最小間隔(どちらも地図単位)
    function processWkt(wkt, mode, r, n, tol, minSp) {
        if (mode === "thin") return thinWkt(wkt, tol);
        return smoothWkt(wkt, r, n, minSp);
    }

    // geoms: パネルで頂点を動かしたあとの形(動かしていなければ null)
    // movedSet: 移動モードで動かした地物の番号 { 番号: true }
    function run(mode, roundness, n, sel, tol, minSp, geoms, movedSet, before) {
        tol = tol || 0;
        minSp = minSp || 0;
        var s = sel || getSelection();
        if (!s || !s.layer || s.features.length === 0) {
            mainWindow.displayToast(tl("地物を選択してください", "Select features first"));
            return;
        }
        var layer = s.layer;
        log("Run: mode=" + mode + " roundness=" + roundness + "% divisions=" + n + " thin=" + tol + " minGap=" + minSp + " count=" + s.features.length +
            " layer=" + safe(function () { return layer.name; }) +
            " wkbType=" + safe(function () { return layer.wkbType(); }));
        var done = 0, skipped = 0;
        var target = isMarkupLayer(layer) ? markupTarget(s) : layerTarget(s);
        target.begin();
        for (var i = 0; i < s.features.length; i++) {
            try {
                var wkt = geoms && geoms[i] ? buildWkt(geoms[i]) : target.read(i);
                if (wkt === null) { skipped++; log("[" + i + "] shape not found"); continue; }
                var nw;
                if (movedSet) {   // 形はパネルで作った最終の形(v2.22: どのタブでも)
                    if (!movedSet[i]) continue;   // 動かしていない地物は書き換えない
                    nw = wkt;
                } else nw = processWkt(wkt, mode, roundness / 100, n, tol, minSp);
                if (!nw) { skipped++; log("[" + i + "] unsupported type: " + String(wkt).substring(0, 40)); continue; }
                if (target.write(i, nw)) {
                    done++;
                    log("[" + i + "] vertices " + (before ? before[i] : countVertices(wkt)) + " → " + countVertices(nw));
                } else { skipped++; log("[" + i + "] rewrite failed"); }
            } catch (e) { skipped++; log("[" + i + "] exception: " + e); }
        }
        target.end();
        log("Result: ok " + done + " / failed " + skipped);
        mainWindow.displayToast(tl((mode === "thin" ? "間引き " : mode === "move" ? "編集 " : mode === "xform" ? "変形 " : "曲線化 ") + done + " 件" + (skipped ? "(失敗 " + skipped + ")" : ""),
                                   (mode === "thin" ? "Thinned " : mode === "move" ? "Edited " : mode === "xform" ? "Transformed " : "Smoothed ") + done + (skipped ? " (failed " + skipped + ")" : "")));
    }

    // ---- 画面 ----------------------------------------------------
    QfToolButton {
        id: tunerButton
        iconSource: Qt.resolvedUrl("icon.svg")
        iconColor: plugin.qfEditMode ? "#808080" : "white"   // QField の編集モード中はグレー(v2.16)
        bgcolor: Theme.darkGray
        round: true
        onClicked: {
            refreshLang();
            if (settingsPanel.opened) { settingsPanel.close(); return; }
            if (plugin.qfEditMode) { mainWindow.displayToast(tl("編集モードでは使用できません", "Not available in edit mode")); return; }
            settingsPanel.open();
        }
        onPressAndHold: logDialog.open()
        // Pen Sketch がツールをオンにするときに、ツールバーの子から探して呼ぶ(v2.15)。
        // パネルが開いていれば閉じる(キャンセルと同じで、実行していない変更は捨てる)。開いていたかを返す
        function vertexTunerPanelClose(caller) {
            var was = settingsPanel.opened;
            plugin.log((caller ? String(caller) : "(unknown)") + " asked to close the panel: " + (was ? "closed" : "already closed"));
            if (was) settingsPanel.close();
            return was;
        }
        // QfToolButton はペンの操作を受けないので、ペン用に TapHandler を足す
        TapHandler {
            acceptedDevices: PointerDevice.Stylus
            gesturePolicy: TapHandler.WithinBounds
            grabPermissions: PointerHandler.CanTakeOverFromAnything
            onTapped: parent.clicked()
            onLongPressed: parent.pressAndHold()
        }
    }

    // ---- プレビュー ----------------------------------------------
    // パネルを開いたときの選択を previewSel に持ち、スライダーを動かすたびに
    // 曲線を計算し直して地図の上の Canvas に描く。保存は「実行」のときだけ。
    property var mapCanvas: iface.mapCanvas()
    property var previewSel: null      // { layer, features }
    property var origPaths: []         // 元の線 [[ [x,y], ... ], ...](プロジェクトCRS)
    property var curvePaths: []        // 曲線
    property var keptPaths: []         // 変更後の頂点
    property var previewGeoms: []      // 選択した地物の解析済みの形(パネルを開いたときに取る)
    property bool previewOn: false
    property string toolMode: "insert"   // "insert"(ベジェ挿入) / "thin"(間引き) / "move"(移動、v2.8) / "xform"(変形、v2.18)
    property var xformCenter: null     // 変形の基準点 = 選択した地物全体の重心(プロジェクトCRS、v2.18)
    property var xformOffset: [0, 0]   // ドラッグで動かした量(プロジェクトCRS、v2.20)
    property var xformHit: []          // 当たり判定用の形 [{ pts: プロジェクトCRS, poly }](v2.20)
    property var xformDrag: null       // ドラッグ中 { unmap, start: 押した地図座標, off0 }
    // 移動モード(v2.8)。頂点を動かすと previewGeoms が変わり、挿入・間引きのプレビューと実行もその形を使う
    // v2.9 で頂点の追加・削除とスナップを足し、パネルのボタン名を「編集」にした
    property string editTool: "move"   // "move"(移動) / "add"(追加) / "delete"(削除)
    property bool pointSel: false      // 選択がポイントだけ(移動だけ使える。v2.9.1)
    property int snapMode: 0           // 0 なし / 1 表示レイヤ / 2 同一レイヤ
    property var vertexGroups: []      // buildVertexGroups の結果。各要素に px, py(プロジェクトCRS)を足す
    property var midpoints: []         // buildMidpoints の結果(追加用)
    property var origGeoms: []         // 開いたときの形(どの地物を変えたかを見る用)
    property var editHistory: []       // 操作する前の状態の写し(1つ戻る用。takeState の結果)
    property int dragGroup: -1         // ドラッグ中の頂点
    property var dragOff: [0, 0]       // 押した位置から頂点までのずれ(画面 px)
    property var dragUnmap: null
    property var dragStartXY: null     // 移動を始めた位置(動かさなかったら履歴から外す)
    property int dragMoves: 0
    property var snapCand: null        // スナップ先 { pv, ps: プロジェクトCRS, sv, ss: 画面 }
    property var snapMark: null        // スナップしている位置(画面)
    property var snapLayerCache: null
    readonly property real hitRadius: 24   // 頂点をつかめる距離(画面 px)
    readonly property real snapRadius: 15  // スナップする距離(画面 px)
    // プレビューの線と頂点の色。選択中の地物は QField が赤系(選択の色)で強調表示し、
    // その上に元の線の灰色を描いても隠れてしまう(v1.8 の実機画面)。
    // 赤系と区別できる青にし、元の線は QField の選択表示に任せる(v1.9)
    readonly property string previewColor: "#0a6cff"

    // レイヤCRSとプロジェクトCRSが違うときは点ごとに変換する(実機未確認)
    property bool crsDiffers: false
    function toProject(paths) {
        if (!crsDiffers) return paths;
        try {
            var lc = layerCrs(previewSel.layer), pc = mapCanvas.mapSettings.destinationCrs;
            return paths.map(function (r) {
                return r.map(function (q) {
                    var p = GeometryUtils.reprojectPoint(GeometryUtils.point(q[0], q[1]), lc, pc);
                    return [p.x, p.y];
                });
            });
        } catch (e) { log("Preview CRS transform failed: " + e); return []; }
    }

    function toProjectPt(x, y) {
        if (!crsDiffers) return [x, y];
        var p = GeometryUtils.reprojectPoint(GeometryUtils.point(x, y), layerCrs(previewSel.layer), mapCanvas.mapSettings.destinationCrs);
        return [p.x, p.y];
    }
    function toLayerPt(x, y) {
        if (!crsDiffers) return [x, y];
        var p = GeometryUtils.reprojectPoint(GeometryUtils.point(x, y), mapCanvas.mapSettings.destinationCrs, layerCrs(previewSel.layer));
        return [p.x, p.y];
    }

    function startPreview() {
        var s = getSelection();
        if (!s || !s.layer || s.features.length === 0) {
            mainWindow.displayToast(tl("地物を選択してください", "Select features first"));
            return false;
        }
        previewSel = s;
        crsDiffers = safe(function () { return layerCrs(s.layer).authid !== mapCanvas.mapSettings.destinationCrs.authid; }) === true;
        if (crsDiffers) log("Layer CRS differs from project CRS: " + safe(function () { return layerCrs(s.layer).authid; }));
        // 形はパネルを開いたときに 1 回だけ取り出して解析しておく(スライダーを動かすたびに取ると重い)
        previewGeoms = s.features.map(function (f) { return parseWkt(geomWkt(f)); });
        // マークアップはコレクションの今の形を使う(v2.11)
        if (isMarkupLayer(s.layer)) {
            attachMarkupItems(s);
            for (var mi = 0; mi < s.features.length; mi++) if (s.markupItems[mi]) previewGeoms[mi] = parseWkt(s.markupItems[mi].wkt);
        }
        // 選択の概要(マークアップかどうかなど)
        log("Selection: layer=" + safe(function () { return s.layer.name; }) +
            " markup=" + isMarkupLayer(s.layer) +
            " wkbType=" + safe(function () { return s.layer.wkbType(); }) +
            " crs=" + safe(function () { return s.layer.crs.authid; }) +
            " count=" + s.features.length);
        var op = [];
        previewGeoms.forEach(function (g) { op = op.concat(pathsOfGeom(g)); });
        origPaths = toProject(op);
        origGeoms = cloneGeoms(previewGeoms);
        try {
            xformCenter = geomsCentroid(previewGeoms, function (q) { return toProjectPt(q[0], q[1]); });
            log("Transform center: " + (xformCenter ? xformCenter.map(fmtNum).join(", ") : "none"));
        } catch (ec) { xformCenter = null; log("Centroid failed: " + ec); }
        // ポイントは編集の「移動」だけ(挿入・間引き・追加・削除はグレー。v2.9.1)
        pointSel = previewGeoms.length > 0 && previewGeoms.every(function (g) { return g && (g.type === "POINT" || g.type === "MULTIPOINT"); });
        if (pointSel) { toolMode = "move"; editTool = "move"; log("Points: Move only"); }
        editHistory = [];
        dragGroup = -1;
        snapLayerCache = null;
        try {
            rebuildEditIndex();
            log("Edit vertices " + vertexGroups.length + ", midpoints " + midpoints.length);
        } catch (eg) { vertexGroups = []; midpoints = []; log("Preparing edit vertices failed: " + eg); }
        previewOn = true;
        updatePreview();
        return true;
    }

    // スライダーを動かしている間は計算が追いつかないので、まとめて間引いて計算する
    function updatePreview() {
        if (!previewOn || !previewSel) return;
        if (!previewTimer.running) previewTimer.start();
    }
    Timer { id: previewTimer; interval: 40; repeat: false; onTriggered: plugin.computePreview() }

    function computePreview() {
        if (!previewOn || !previewSel) return;
        var t0 = Date.now();
        var r = Math.round(roundSlider.value) / 100, n = Math.round(divSlider.value);
        var thin = toolMode === "thin", move = toolMode === "move";
        var tol = thin ? thinTolerance() : 0;
        var minSp = thin ? 0 : pxToMap(Math.round(spaceSlider.value));
        var cp = [];
        if (toolMode === "xform") {
            var polys = [];
            xformedGeoms().forEach(function (g) {
                var isPoly = g && (g.type === "POLYGON" || g.type === "MULTIPOLYGON");
                pathsInfo(g).forEach(function (i) { cp.push(i.path); polys.push(isPoly); });
            });
            curvePaths = toProject(cp);
            xformHit = curvePaths.map(function (pts, k) { return { pts: pts, poly: polys[k] }; });
            keptPaths = curvePaths;
            previewCanvas.requestPaint();
            return;
        }
        tabResultGeoms().forEach(function (g) { if (g) cp = cp.concat(pathsOfGeom(g)); });
        // 点はどちらのモードでも、変更後の頂点(v1.8)。線と同じ点列を使う
        curvePaths = toProject(cp);
        keptPaths = curvePaths;
        previewCanvas.requestPaint();
        var ms = Date.now() - t0;
        if (ms > 50) log("Preview computed in " + ms + "ms");
    }

    // QField は選択中の地物を選択の色で、プラグインの描画より上に描くので、
    // 青いプレビューが下に隠れた(v1.9 の実機画面)。プレビュー中だけ選択の色を
    // 半透明の灰色にし、閉じたら元に戻す(v2.0 の実機で効くことを確認)。
    // パネルを開いたままプラグインが読み直されると灰色のまま残り、次に開いたとき灰色を
    // 「元の色」として覚えてしまった(v2.6 の実機ログ)。元の色は設定にも保存し、今の色が
    // 灰色ならそちらを使う(v2.7)。
    readonly property string dimColor: "#66808080"
    property var savedSelectionColor: null
    function dimSelection() {
        try {
            var ff = iface.findItemByObjectName("featureForm");
            if (!ff || ff.selectionColor === undefined) { log("No selectionColor"); return; }
            var cur = String(ff.selectionColor);
            if (cur.toLowerCase() === dimColor) {
                cur = store ? String(store.value("global_origSelColor", "#ff7777")) : "#ff7777";
                log("Selection color was left gray; using " + cur + " as the original");
            } else if (store) {
                store.setValue("global_origSelColor", cur); store.sync();
            }
            savedSelectionColor = cur;
            ff.selectionColor = dimColor;
            log("Selection color " + savedSelectionColor + " -> " + ff.selectionColor);
        } catch (e) { log("Changing selection color failed: " + e); }
    }
    function restoreSelection() {
        if (savedSelectionColor === null) return;
        try {
            var ff = iface.findItemByObjectName("featureForm");
            if (ff) ff.selectionColor = savedSelectionColor;
        } catch (e) { log("Restoring selection color failed: " + e); }
        savedSelectionColor = null;
    }

    // Pen Sketch のツールがオンだと、その描画用の層(地図の一番上)がペンの操作を取ってしまい、
    // 頂点をドラッグできなかった(v2.8 debug の実機)。パネルを開いたら、同じツールバーにある
    // Pen Sketch のボタンの penSketchToolOff を呼んでツールをオフにする。閉じても戻さない。
    // その関数がない版の Pen Sketch なら何もしない
    function turnOffPenSketch() {
        try {
            var kids = tunerButton.parent ? tunerButton.parent.children : [];
            for (var i = 0; i < kids.length; i++) {
                if (typeof kids[i].penSketchToolOff === "function") {
                    log("Pen Sketch tool off: " + kids[i].penSketchToolOff("Vertex Tuner"));
                    return;
                }
            }
        } catch (e) { log("Could not turn off the Pen Sketch tool: " + e); }
    }

    // パネルの開閉を Pen Sketch に知らせる(v2.21)。Pen Sketch は、開いている間はレイヤ名の帯を隠す。
    // その関数がない版の Pen Sketch なら何もしない
    function tellPenSketch(open) {
        try {
            var kids = tunerButton.parent ? tunerButton.parent.children : [];
            for (var i = 0; i < kids.length; i++) {
                if (typeof kids[i].vertexTunerPanelState === "function") { kids[i].vertexTunerPanelState(open); return; }
            }
        } catch (e) { log("Could not tell Pen Sketch about the panel: " + e); }
    }

    function stopPreview() {
        previewOn = false;
        previewSel = null;
        origPaths = [];
        curvePaths = [];
        keptPaths = [];
        previewGeoms = [];
        vertexGroups = [];
        midpoints = [];
        origGeoms = [];
        editHistory = [];
        dragGroup = -1;
        snapCand = null;
        snapMark = null;
        snapLayerCache = null;
        xformCenter = null;
        xformOffset = [0, 0];
        tabTouched = false;
        neutralTabs = ({});
        pendingState = null;
        lastStep = "";
        xformHit = [];
        xformDrag = null;
        previewCanvas.requestPaint();
    }

    // 地図座標 ⇔ 画面座標。画面の左上・右上・左下を screenToCoordinate で地図座標にし、
    // その間を一次変換(アフィン)で割り当てる。点ごとに API を呼ばないので速い。
    // 地図を回転していても合う(v2.9.3、#25。前は左上と右下だけで比例にしていたので、
    // 回転するとプレビューや頂点のドラッグがずれた)
    function screenFrame(w, h) {
        var ms = mapCanvas.mapSettings;
        var a = ms.screenToCoordinate(Qt.point(0, 0));
        var b = ms.screenToCoordinate(Qt.point(w, 0));
        var c = ms.screenToCoordinate(Qt.point(0, h));
        var ux = (b.x - a.x) / w, uy = (b.y - a.y) / w;    // 画面の x 方向 1px の地図上の向きと長さ
        var vx = (c.x - a.x) / h, vy = (c.y - a.y) / h;    // 画面の y 方向 1px
        return { ax: a.x, ay: a.y, ux: ux, uy: uy, vx: vx, vy: vy, det: ux * vy - uy * vx };
    }
    function screenMapper(w, h) {
        var f = screenFrame(w, h);
        return function (q) {
            var dx = q[0] - f.ax, dy = q[1] - f.ay;
            return [(dx * f.vy - dy * f.vx) / f.det, (f.ux * dy - f.uy * dx) / f.det];
        };
    }
    // screenMapper の逆(画面座標 → プロジェクトCRS)。描くときと同じ変換で戻すので、表示とずれない
    function screenUnmapper(w, h) {
        var f = screenFrame(w, h);
        return function (sx, sy) { return [f.ax + sx * f.ux + sy * f.vx, f.ay + sx * f.uy + sy * f.vy]; };
    }

    // ---- 編集モード(v2.8 移動、v2.9 追加・削除・スナップ) ----------
    // 操作のたびに、その前の状態の写しを editHistory に積む(「1つ戻る」用。v2.24 で全タブ共通にした)。
    // 追加・削除で頂点の数が変わったら、まとめた頂点と中間点を作り直す
    function cloneGeoms(gs) { return JSON.parse(JSON.stringify(gs)); }
    function rebuildEditIndex() {
        var groups = buildVertexGroups(previewGeoms);
        groups.forEach(function (g) { var p = toProjectPt(g.x, g.y); g.px = p[0]; g.py = p[1]; });
        vertexGroups = groups;
        midpoints = buildMidpoints(previewGeoms);
    }
    // 状態 = 形、タブ、各タブの値。スライダー・ドラッグ・頂点の操作のどれも、1回分ずつ戻せる
    function takeState() {
        return {
            geoms: cloneGeoms(previewGeoms), mode: toolMode, touched: tabTouched, neutral: neutralTabs,
            round: roundSlider.value, space: spaceSlider.value, div: divSlider.value, thin: thinSlider.value,
            scale: scaleSlider.value, rot: rotSlider.value, offset: xformOffset.slice()
        };
    }
    function pushHistory() { pendingState = null; lastStep = ""; editHistory = editHistory.concat([takeState()]); }
    function popHistory() {
        var last = editHistory[editHistory.length - 1];
        editHistory = editHistory.slice(0, editHistory.length - 1);
        return last;
    }
    // スライダーとまとめて移動は、始めたときに beginOp で状態を控え、値が本当に変わったときに積む
    // (触っただけでは増やさない)。stepKey は −/+ のボタンの印。続けて押した分は1回と数える
    property var pendingState: null
    property string lastStep: ""
    property double lastStepAt: 0
    function beginOp(stepKey) {
        if (!previewOn) return;
        var now = Date.now(), key = stepKey || "";
        var same = key !== "" && key === lastStep && now - lastStepAt < 1000;
        lastStepAt = now;
        if (same) { pendingState = null; return; }
        lastStep = "";
        pendingState = takeState();
        pendingState.stepKey = key;
    }
    function opChanged() {
        if (!pendingState) return;
        var st = pendingState;
        pendingState = null;
        lastStep = st.stepKey || "";
        editHistory = editHistory.concat([st]);
    }
    // 1つ戻る。別のタブでした操作なら、そのタブに移って戻す
    function undoEdit() {
        if (editHistory.length === 0 || dragGroup >= 0 || xformDrag) return;
        var st = popHistory();
        pendingState = null;
        lastStep = "";
        paramsLoading = true;
        roundSlider.value = st.round; spaceSlider.value = st.space; divSlider.value = st.div;
        thinSlider.value = st.thin; scaleSlider.value = st.scale; rotSlider.value = st.rot;
        paramsLoading = false;
        previewGeoms = st.geoms;
        xformOffset = st.offset;
        neutralTabs = st.neutral;
        tabTouched = st.touched;
        toolMode = st.mode;
        rebuildEditIndex();
        updateXformCenter();
        log("Undo -> tab " + toolMode + " (" + editHistory.length + " left)");
        updatePreview();
    }
    function updateXformCenter() {
        try { xformCenter = geomsCentroid(previewGeoms, function (q) { return toProjectPt(q[0], q[1]); }); }
        catch (e) { xformCenter = null; log("Centroid failed: " + e); }
    }
    // ---- タブを移るときの仮確定(v2.22) ----------------------------
    // タブで値を動かした・編集したときだけ、タブを移るときにその形を previewGeoms(次のタブの元)にする。
    // 何も触らずに移ったときは仮確定しない。保存は「実行」のときだけ
    property bool tabTouched: false     // 今のタブで値を動かしたか
    property bool paramsLoading: false  // スライダーをプログラムで変えている間(触った扱いにしない)
    property var neutralTabs: ({})      // 仮確定して値を「変えない」に戻したタブ(実行のとき設定に保存しない)
    function markTouched() { if (paramsLoading) return; opChanged(); tabTouched = true; }
    // 今のタブの値を previewGeoms にかけた形(プレビュー・仮確定・実行で同じもの)
    function tabResultGeoms() {
        if (toolMode === "xform") return xformedGeoms();
        if (toolMode === "move") return previewGeoms;
        var thin = toolMode === "thin";
        var tol = thin ? thinTolerance() : 0;
        var r = Math.round(roundSlider.value) / 100, n = Math.round(divSlider.value);
        var minSp = thin ? 0 : pxToMap(Math.round(spaceSlider.value));
        return previewGeoms.map(function (g) {
            var ng = thin ? thinGeom(g, tol) : smoothGeom(g, r, n, minSp);
            return ng || g;   // ポイントなど対象外の形はそのまま
        });
    }
    // タブの値を「変えない」(丸み 0%、間引き 0px、100%・0°・移動なし)にする
    function neutralizeTab(m) {
        paramsLoading = true;
        if (m === "insert") roundSlider.value = 0;
        if (m === "thin") thinSlider.value = 0;
        if (m === "xform") { scaleSlider.value = 100; rotSlider.value = 0; xformOffset = [0, 0]; }
        paramsLoading = false;
        if (m !== "insert" && m !== "thin") return;
        var nt = {};
        for (var k in neutralTabs) nt[k] = neutralTabs[k];
        nt[m] = true;
        neutralTabs = nt;
    }
    function commitTab() {
        var m = toolMode, changed = false;
        if (m === "xform") changed = !xformIdle();
        else if (m === "insert" || m === "thin") changed = tabTouched;
        if (!changed) return;
        var ng = tabResultGeoms();
        var before = previewGeoms.map(buildWkt).join("|");
        if (ng.map(buildWkt).join("|") === before) { log("Tab " + m + ": no shape change, not committed"); return; }
        if (m === "insert") { setVal("roundness", Math.round(roundSlider.value)); setVal("divisions", Math.round(divSlider.value)); setVal("minSpacePx", Math.round(spaceSlider.value)); }
        if (m === "thin") setVal("thinPx", thinPxOf(thinSlider.value));
        previewGeoms = JSON.parse(JSON.stringify(ng));   // 履歴は操作のときに積んである(仮確定では見た目が変わらない)
        // 戻ってきたときに同じ変更を重ねてかけないよう、値を「変えない」にする
        neutralizeTab(m);
        try { rebuildEditIndex(); } catch (e) { log("Rebuild after commit failed: " + e); }
        log("Tab " + m + " committed (history " + editHistory.length + ")");
    }
    function switchMode(m) {
        if (m === toolMode) return;
        commitTab();
        // 仮確定や頂点の編集のあとは、まだ使っていないタブも「変えない」値から始める(v2.23)。
        // 覚えている値のままだと、移っただけで形が変わって見えた
        if ((m === "insert" || m === "thin") && changedFeatures()) neutralizeTab(m);
        pendingState = null;
        lastStep = "";
        toolMode = m;
        tabTouched = false;
        if (m === "xform") {
            updateXformCenter();   // 仮確定や編集で形が変わっているので、重心を取り直す
        }
        updatePreview();
    }
    // 開いたときと形が変わった地物の番号 { 番号: true }
    function changedFeatures(gs) {
        gs = gs || previewGeoms;
        var set = {}, n = 0;
        for (var i = 0; i < gs.length; i++) {
            if (gs[i] && origGeoms[i] && buildWkt(gs[i]) !== buildWkt(origGeoms[i])) { set[i] = true; n++; }
        }
        return n > 0 ? set : null;
    }
    // 変形(v2.18): 拡大率(%)と回転(度、時計回り)のスライダーの値で、previewGeoms を写して変形する。
    // 計算はプロジェクトCRS(地図の見た目)で行い、レイヤの座標に戻す
    function xformScale() { return Math.round(scaleSlider.value) / 100; }
    function xformAngle() { return Math.round(rotSlider.value); }
    function xformMoved() { return xformOffset[0] !== 0 || xformOffset[1] !== 0; }
    function xformIdle() { return xformScale() === 1 && xformAngle() === 0 && !xformMoved(); }
    function xformedGeoms() {
        if (!xformCenter || xformIdle()) return previewGeoms;
        var toP = crsDiffers ? function (q) { return toProjectPt(q[0], q[1]); } : null;
        var toL = crsDiffers ? function (r) { return toLayerPt(r[0], r[1]); } : null;
        return xformGeoms(previewGeoms, xformCenter, xformScale(), xformAngle(), toP, toL, xformOffset);
    }
    // 今の基準点(動かした分も足す)。拡大・回転は動かした先の重心のまわりで行う
    function xformPivot() { return xformCenter ? [xformCenter[0] + xformOffset[0], xformCenter[1] + xformOffset[1]] : null; }
    // 変形: 選択地物の上を押したら、まとめて動かす(v2.20)。それ以外は地図の操作になる
    function hitXform(x, y) {
        if (!previewOn || toolMode !== "xform" || xformHit.length === 0) return false;
        try {
            var map = screenMapper(mapCanvas.width, mapCanvas.height);
            var sp = xformHit.map(function (h) { return { pts: h.pts.map(function (q) { return map(q); }), poly: h.poly }; });
            return hitShapes(sp, x, y, hitRadius);
        } catch (e) { return false; }
    }
    function xformDragStart(press) {
        try {
            var un = screenUnmapper(mapCanvas.width, mapCanvas.height);
            beginOp();
            xformDrag = { unmap: un, start: un(press.x, press.y), off0: xformOffset.slice() };
        } catch (e) { xformDrag = null; log("Move start exception: " + e); }
    }
    function xformDragMove(pos) {
        if (!xformDrag) return;
        var p = xformDrag.unmap(pos.x, pos.y);
        var o = [xformDrag.off0[0] + p[0] - xformDrag.start[0], xformDrag.off0[1] + p[1] - xformDrag.start[1]];
        if (o[0] === xformOffset[0] && o[1] === xformOffset[1]) return;
        opChanged();
        xformOffset = o;
        updatePreview();
    }
    function xformDragEnd() {
        if (!xformDrag) return;
        xformDrag = null;
        log("Moved by " + xformOffset.map(fmtNum).join(", "));
    }
    function midProject(m) { return toProjectPt((m.a[0] + m.b[0]) / 2, (m.a[1] + m.b[1]) / 2); }
    function setEditTool(t) {
        editTool = t;
        setVal("editTool", t === "add" ? 1 : t === "delete" ? 2 : 0);
        snapMark = null;
        previewCanvas.requestPaint();
    }
    function setSnapMode(m) {
        snapMode = m;
        setVal("snap", m);
        snapLayerCache = null;
    }

    // 画面の (x, y) の近くにある頂点の番号。無ければ -1。地図の上の入力欄の
    // containmentMask から呼ぶので、頂点(追加では中間点)の近くを押したときだけプラグインが
    // 受け取り、それ以外は QField の地図の操作になる
    function hitVertex(x, y) {
        if (!previewOn || toolMode !== "move" || vertexGroups.length === 0) return -1;
        try {
            var map = screenMapper(mapCanvas.width, mapCanvas.height);
            var pts = vertexGroups.map(function (g) { return map([g.px, g.py]); });
            return nearestIndex(pts, x, y, hitRadius);
        } catch (e) { return -1; }
    }
    function hitMid(x, y) {
        if (!previewOn || toolMode !== "move" || midpoints.length === 0) return -1;
        try {
            var map = screenMapper(mapCanvas.width, mapCanvas.height);
            var pts = midpoints.map(function (m) { return map(midProject(m)); });
            return nearestIndex(pts, x, y, hitRadius);
        } catch (e) { return -1; }
    }
    function hitTarget(x, y) { return editTool === "add" ? hitMid(x, y) : hitVertex(x, y); }
    function groupAt(x, y) {
        for (var i = 0; i < vertexGroups.length; i++) if (vertexGroups[i].x === x && vertexGroups[i].y === y) return i;
        return -1;
    }
    // 中間点に頂点を足し、その頂点の番号を返す
    function addAtMid(mi) {
        var m = midpoints[mi];
        var x = (m.a[0] + m.b[0]) / 2, y = (m.a[1] + m.b[1]) / 2;
        pushHistory();
        insertAtMid(m, x, y);
        rebuildEditIndex();
        log("Vertex added " + x + "," + y + " (features " + m.segs.length + ")");
        return groupAt(x, y);
    }

    // タップ。追加: 中間点に頂点を足す / 削除: 頂点を消す / 移動: 何もしない
    // (タップを受けるのは、QField の地物のタップや長押しの選択に渡さないため)
    function tapAt(pos) {
        try {
            if (editTool === "add") {
                var mi = hitMid(pos.x, pos.y);
                if (mi >= 0) { addAtMid(mi); updatePreview(); }
            } else if (editTool === "delete") {
                var gi = hitVertex(pos.x, pos.y);
                if (gi < 0) return;
                pushHistory();
                var g = vertexGroups[gi];
                if (!deleteGroup(g)) {
                    popHistory();
                    log("Cannot delete (too few vertices) " + g.x + "," + g.y);
                    mainWindow.displayToast(tl("これ以上頂点を減らせません", "Cannot remove more vertices"));
                    return;
                }
                rebuildEditIndex();
                log("Vertex deleted " + g.x + "," + g.y + " (" + g.refs.length + " points)");
                updatePreview();
            }
        } catch (e) { log("Tap handling exception: " + e); }
    }

    function dragStart(press, pos) {
        dragGroup = -1;
        if (editTool === "delete") return;
        try {
            var gi;
            if (editTool === "add") {
                var mi = hitMid(press.x, press.y);
                if (mi < 0) mi = hitMid(pos.x, pos.y);
                if (mi < 0) { log("No midpoint at drag start"); return; }
                gi = addAtMid(mi);
                dragStartXY = null;   // 追加は動かさなくても履歴に残す
            } else {
                gi = hitVertex(press.x, press.y);
                if (gi < 0) gi = hitVertex(pos.x, pos.y);
                if (gi < 0) { log("No vertex at drag start"); return; }
                pushHistory();
                dragStartXY = [vertexGroups[gi].x, vertexGroups[gi].y];
            }
            if (gi < 0) { log("Added vertex not found"); return; }
            var g = vertexGroups[gi];
            var s = screenMapper(mapCanvas.width, mapCanvas.height)([g.px, g.py]);
            dragOff = [s[0] - press.x, s[1] - press.y];
            dragUnmap = screenUnmapper(mapCanvas.width, mapCanvas.height);
            dragMoves = 0;
            dragGroup = gi;
            prepareSnap(gi);
            previewCanvas.requestPaint();
        } catch (e) { dragGroup = -1; log("Drag start exception: " + e); }
    }
    function dragMove(pos) {
        if (dragGroup < 0 || !dragUnmap) return;
        try {
            var g = vertexGroups[dragGroup];
            var sx = pos.x + dragOff[0], sy = pos.y + dragOff[1];
            var p = null;
            if (snapCand) {
                var hit = findSnap(sx, sy, snapCand.sv, snapCand.ss, snapRadius);
                if (hit && hit.kind === "v") {
                    p = snapCand.pv[hit.i].slice();
                    snapMark = snapCand.sv[hit.i];
                } else if (hit) {
                    var a = snapCand.ps[hit.i], b = snapCand.ss[hit.i];
                    p = [a[0] + hit.t * (a[2] - a[0]), a[1] + hit.t * (a[3] - a[1])];
                    snapMark = [b[0] + hit.t * (b[2] - b[0]), b[1] + hit.t * (b[3] - b[1])];
                } else snapMark = null;
            }
            if (!p) p = dragUnmap(sx, sy);
            var l = toLayerPt(p[0], p[1]);
            moveGroup(g, l[0], l[1]);
            g.px = p[0]; g.py = p[1];
            dragMoves++;
            updatePreview();
        } catch (e) { log("Drag exception: " + e); }
    }
    function dragEnd() {
        if (dragGroup < 0) return;
        var g = vertexGroups[dragGroup];
        if (dragStartXY && g && g.x === dragStartXY[0] && g.y === dragStartXY[1]) popHistory();   // 動かさなかった
        else if (g) log("Vertex -> " + g.x + "," + g.y + (snapMark ? " (snapped)" : "") + " (history " + editHistory.length + ")");
        dragGroup = -1;
        snapMark = null;
        snapCand = null;
        rebuildEditIndex();   // スナップで重なった頂点を、次からは一緒に動かす
        updatePreview();
    }

    // ---- スナップ(v2.9) ------------------------------------------
    // ドラッグを始めたときに、スナップ先の頂点と辺(プロジェクトCRS と画面座標)を集める。
    // 選択中の地物は編集中の形を使い、動かす頂点とそのとなりの頂点・つながる辺は除く。
    // ほかの地物は画面内のものだけを読み、表示範囲が同じ間は読み直さない
    function prepareSnap(gi) {
        snapCand = null;
        snapMark = null;
        if (snapMode === 0) return;
        var t0 = Date.now();
        var pv = [], ps = [];
        var lc = loadSnapLayerCands();
        if (lc) { pv = lc.pv.slice(); ps = lc.ps.slice(); }
        var dragged = vertexGroups[gi].refs.map(function (r) { return r.q; });
        previewGeoms.forEach(function (geom) {
            pathsInfo(geom).forEach(function (info) {
                var p = info.path, n = p.length, m = info.closed ? n - 1 : n;
                function dr(k) {
                    if (info.closed) k = ((k % m) + m) % m;
                    else if (k < 0 || k >= n) return false;
                    return dragged.indexOf(p[k]) >= 0 || (info.closed && k === 0 && dragged.indexOf(p[n - 1]) >= 0);
                }
                for (var k = 0; k < m; k++) {
                    if (!dr(k) && !dr(k - 1) && !dr(k + 1)) pv.push(toProjectPt(p[k][0], p[k][1]));
                }
                for (var k2 = 0; k2 + 1 < n; k2++) {
                    if (dr(k2) || dr(k2 + 1)) continue;
                    var a = toProjectPt(p[k2][0], p[k2][1]), b = toProjectPt(p[k2 + 1][0], p[k2 + 1][1]);
                    ps.push([a[0], a[1], b[0], b[1]]);
                }
            });
        });
        var map = screenMapper(mapCanvas.width, mapCanvas.height);
        snapCand = {
            pv: pv, ps: ps,
            sv: pv.map(function (q) { return map(q); }),
            ss: ps.map(function (s) { var a = map([s[0], s[1]]), b = map([s[2], s[3]]); return [a[0], a[1], b[0], b[1]]; })
        };
        var ms0 = Date.now() - t0;
        if (ms0 > 200) log("Snap targets prepared in " + ms0 + "ms (vertices " + pv.length + ", edges " + ps.length + ")");
    }
    // 選択中でない地物のスナップ先。1: 表示中のベクタレイヤ、2: 編集中のレイヤ
    function loadSnapLayerCands() {
        var ms = mapCanvas.mapSettings, ext = ms.visibleExtent;
        var key = snapMode + "|" + ext.xMinimum + "|" + ext.yMinimum + "|" + ext.xMaximum + "|" + ext.yMaximum;
        if (snapLayerCache && snapLayerCache.key === key) return snapLayerCache;
        var t0 = Date.now();
        var layers = [];
        if (snapMode === 2) layers = [previewSel.layer];
        else { try { var ls = ms.layers; for (var i = 0; i < ls.length; i++) layers.push(ls[i]); } catch (e) { log("Getting visible layers failed: " + e); } }
        var selIds = {};
        previewSel.features.forEach(function (f) { selIds[safe(function () { return f.id; })] = true; });
        var pc = ms.destinationCrs, pv = [], ps = [], limit = 20000, full = false;
        for (var li = 0; li < layers.length && !full; li++) {
            var layer = layers[li];
            if (!layer || typeof layer.wkbType !== "function") continue;
            var name = safe(function () { return layer.name; });
            var same = safe(function () { return layer.crs.authid === pc.authid; }) === true;
            var lcrs = layer.crs;
            var it = null, how = "";
            try {
                if (same) { it = LayerUtils.createFeatureIteratorFromRectangle(layer, ext); how = "rect"; }
                else {
                    // CRS が違うレイヤは、画面の四隅をレイヤCRSにして範囲の式で読む(実機未確認)
                    var cs = [[ext.xMinimum, ext.yMinimum], [ext.xMaximum, ext.yMinimum], [ext.xMaximum, ext.yMaximum], [ext.xMinimum, ext.yMaximum]].map(function (c) {
                        var q = GeometryUtils.reprojectPoint(GeometryUtils.point(c[0], c[1]), pc, lcrs); return q.x + " " + q.y;
                    });
                    var wkt = "POLYGON((" + cs.join(",") + "," + cs[0] + "))";
                    it = LayerUtils.createFeatureIteratorFromExpression(layer, "bbox($geometry, geom_from_wkt('" + wkt + "'))");
                    how = "expr";
                }
            } catch (e) { log(name + ": cannot read snap features " + e); continue; }
            var nf = 0, nv0 = pv.length;
            try {
                while (it.hasNext()) {
                    var f = it.next();
                    if (layer === previewSel.layer && selIds[f.id]) continue;
                    var g = parseWkt(geomWkt(f));
                    if (!g) continue;
                    nf++;
                    collectPaths(g.body).forEach(function (path) {
                        var pts = path.map(function (q) {
                            if (same) return [q[0], q[1]];
                            var r = GeometryUtils.reprojectPoint(GeometryUtils.point(q[0], q[1]), lcrs, pc); return [r.x, r.y];
                        });
                        for (var k = 0; k < pts.length; k++) {
                            pv.push(pts[k]);
                            if (k + 1 < pts.length) ps.push([pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1]]);
                        }
                    });
                    if (pv.length > limit) { full = true; log("Too many snap targets; stopped at " + limit + " points"); break; }
                }
            } catch (e2) { log(name + ": exception while reading snap features " + e2); }
            try { it.close(); } catch (e3) {}
        }
        snapLayerCache = { key: key, pv: pv, ps: ps };
        var ms1 = Date.now() - t0;
        if (ms1 > 200) log("Snap features read in " + ms1 + "ms (layers " + layers.length + ", vertices " + pv.length + ")");
        return snapLayerCache;
    }

    // 間引きの幅(画面の px)を、今の縮尺での地図単位に直す。
    // レイヤCRSとプロジェクトCRSが違うときは単位が合わないことがある(未対応)。
    // 間引きの幅のスライダーは目盛りの番号(0〜24)。1px 以下は 0.2px 刻み、その上は 1px 刻み(v2.13)
    //   番号 0〜5 → 0, 0.2, … 1.0px、番号 6〜24 → 2〜20px
    function thinPxOf(i) { i = Math.round(i); return i <= 5 ? Math.round(i * 2) / 10 : i - 4; }
    function thinIndexOf(px) { px = Number(px) || 0; return px <= 1 ? Math.round(px * 5) : Math.min(24, Math.round(px) + 4); }
    function thinTolerance() { return pxToMap(thinPxOf(thinSlider.value)); }
    // 画面の px を今の縮尺での、地物の座標の単位に直す(間引きの幅、挿入の最小間隔で使う)。
    // 計算は地物の座標(レイヤの CRS)で行うので、CRS がプロジェクトと違えばレイヤの単位で測る(v2.12.2)。
    // 前はプロジェクトの単位(m)のまま度に使い、間引くと 2 点になった(v2.12.1 の実機)。
    function pxToMap(px) {
        if (!(px > 0)) return 0;
        try {
            var w = mapCanvas.width > 0 ? mapCanvas.width : 100;
            var h = mapCanvas.height > 0 ? mapCanvas.height : 100;
            var ms = mapCanvas.mapSettings;
            // 画面の中央の高さで、左端から右端まで(緯度で長さが変わる地理座標のため中央で測る)
            var a = ms.screenToCoordinate(Qt.point(0, h / 2)), b = ms.screenToCoordinate(Qt.point(w, h / 2));
            var pa = [a.x, a.y], pb = [b.x, b.y];
            if (crsDiffers && previewSel) { pa = toLayerPt(a.x, a.y); pb = toLayerPt(b.x, b.y); }
            // 地図が回転していても長さで測る(v2.9.3)
            return px * Math.sqrt((pb[0] - pa[0]) * (pb[0] - pa[0]) + (pb[1] - pa[1]) * (pb[1] - pa[1])) / w;
        } catch (e) { log("px to map units conversion failed: " + e); return 0; }
    }

    Item {
        id: previewLayer
        parent: plugin.mapCanvas
        anchors.fill: parent
        z: 900
        enabled: false          // 地図の操作はそのまま QField に渡す
        visible: plugin.previewOn
        Canvas {
            id: previewCanvas
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                if (!plugin.previewOn) return;
                var map;
                try { map = plugin.screenMapper(width, height); } catch (e) { plugin.log("Coordinate transform failed: " + e); return; }
                function draw(paths, color, lw) {
                    ctx.strokeStyle = color; ctx.lineWidth = lw;
                    ctx.lineJoin = "round"; ctx.lineCap = "round";
                    for (var i = 0; i < paths.length; i++) {
                        var r = paths[i];
                        ctx.beginPath();
                        for (var k = 0; k < r.length; k++) {
                            var p = map(r[k]);
                            if (k === 0) ctx.moveTo(p[0], p[1]); else ctx.lineTo(p[0], p[1]);
                        }
                        ctx.stroke();
                    }
                }
                // 白い縁で背景や選択の表示から浮かせる
                draw(plugin.curvePaths, "white", 6);
                draw(plugin.curvePaths, plugin.previewColor, 3);
                // 変更後の頂点
                // 白い縁があると点が詰んだときに線が見えにくかった(v1.9 の実機画面)ので縁なし・小さめ
                if (plugin.toolMode === "move") {
                    // 編集モードはつかみやすいよう、頂点を大きく白い縁付きにする。ドラッグ中の頂点はさらに大きく
                    for (var j = 0; j < plugin.vertexGroups.length; j++) {
                        var g = plugin.vertexGroups[j];
                        var s = map([g.px, g.py]);
                        var h = j === plugin.dragGroup ? 9 : 5;
                        ctx.fillStyle = "white";
                        ctx.fillRect(s[0] - h - 2, s[1] - h - 2, 2 * h + 4, 2 * h + 4);
                        ctx.fillStyle = plugin.editTool === "delete" ? "#e53935" : plugin.previewColor;
                        ctx.fillRect(s[0] - h, s[1] - h, 2 * h, 2 * h);
                    }
                    // 追加: 辺の中間点を白抜きの四角で
                    if (plugin.editTool === "add" && plugin.dragGroup < 0) {
                        ctx.lineWidth = 2;
                        ctx.strokeStyle = plugin.previewColor;
                        ctx.fillStyle = "white";
                        for (var m = 0; m < plugin.midpoints.length; m++) {
                            var c = map(plugin.midProject(plugin.midpoints[m]));
                            ctx.fillRect(c[0] - 5, c[1] - 5, 10, 10);
                            ctx.strokeRect(c[0] - 5, c[1] - 5, 10, 10);
                        }
                    }
                    // スナップしている位置
                    if (plugin.snapMark) {
                        ctx.lineWidth = 3;
                        ctx.strokeStyle = "#ff9500";
                        ctx.beginPath();
                        ctx.arc(plugin.snapMark[0], plugin.snapMark[1], 12, 0, 2 * Math.PI);
                        ctx.stroke();
                    }
                    return;
                }
                // 変形: 基準点(重心)を十字で
                if (plugin.toolMode === "xform" && plugin.xformCenter) {
                    var cc = map(plugin.xformPivot());
                    [["white", 6], ["#e53935", 3]].forEach(function (st) {
                        ctx.strokeStyle = st[0]; ctx.lineWidth = st[1];
                        ctx.beginPath();
                        ctx.moveTo(cc[0] - 10, cc[1]); ctx.lineTo(cc[0] + 10, cc[1]);
                        ctx.moveTo(cc[0], cc[1] - 10); ctx.lineTo(cc[0], cc[1] + 10);
                        ctx.stroke();
                    });
                }
                ctx.fillStyle = plugin.previewColor;
                for (var i = 0; i < plugin.keptPaths.length; i++) {
                    var r = plugin.keptPaths[i];
                    for (var k = 0; k < r.length; k++) {
                        var p = map(r[k]);
                        ctx.fillRect(p[0] - 2.5, p[1] - 2.5, 5, 5);   // 円より速い四角(v2.4)
                    }
                }
            }
        }
    }

    // 地図が動いたら描き直す
    Connections {
        target: plugin.mapCanvas ? plugin.mapCanvas.mapSettings : null
        ignoreUnknownSignals: true
        function onExtentChanged() { if (plugin.previewOn) previewCanvas.requestPaint(); }
        function onVisibleExtentChanged() { if (plugin.previewOn) previewCanvas.requestPaint(); }
        function onRotationChanged() { if (plugin.previewOn) previewCanvas.requestPaint(); }
    }

    // 変形で選択地物をドラッグしてまとめて動かす入力欄(v2.20)。moveInput と同じく、
    // 地物の上だけを自分の範囲にするので、地物から離れたところの操作は地図の移動・拡大になる
    Item {
        id: xformInput
        parent: plugin.mapCanvas
        anchors.fill: parent
        z: 901
        enabled: plugin.previewOn && plugin.toolMode === "xform"
        visible: enabled
        containmentMask: QtObject {
            function contains(point: point): bool { return !plugin.onQfPanel(point) && plugin.hitXform(point.x, point.y); }
        }
        DragHandler {
            target: null
            dragThreshold: 0
            acceptedDevices: PointerDevice.AllDevices
            grabPermissions: PointerHandler.CanTakeOverFromAnything
            onActiveChanged: {
                if (active) plugin.xformDragStart(centroid.pressPosition);
                else plugin.xformDragEnd();
            }
            onCentroidChanged: { if (active) plugin.xformDragMove(centroid.position); }
            onCanceled: plugin.log("Move canceled")
        }
    }

    // QField の地物の一覧のパネル(objectName featureForm)の上か(v2.19、Pen Sketch v1.47 #33 と同じ)。
    // 「選択した地物を処理」もこのパネルの中に出る。パネルの下に頂点が隠れていても、パネルの上の操作ではつかまない
    property var qfFeatureForm: null
    function onQfPanel(pos) {
        try {
            if (!qfFeatureForm) qfFeatureForm = iface.findItemByObjectName("featureForm");
            var ff = qfFeatureForm;
            if (!ff || !ff.visible || ff.state === "Hidden" || ff.width <= 0 || ff.height <= 0) return false;
            var q = ff.mapToItem(moveInput, 0, 0);
            return pos.x >= q.x && pos.x <= q.x + ff.width && pos.y >= q.y && pos.y <= q.y + ff.height;
        } catch (e) { return false; }
    }
    // 移動モードで頂点をつかむ入力欄(v2.8)。containmentMask で頂点の近くだけを
    // 自分の範囲にするので、頂点から離れたところの操作は下の地図に届く(v2.8 の実機で確認)
    Item {
        id: moveInput
        parent: plugin.mapCanvas
        anchors.fill: parent
        z: 901
        enabled: plugin.previewOn && plugin.toolMode === "move"
        visible: enabled
        containmentMask: QtObject {
            function contains(point: point): bool { return !plugin.onQfPanel(point) && plugin.hitTarget(point.x, point.y) >= 0; }
        }
        // タップ(追加・削除)。押した時点で受け取り、QField の地物のタップや長押しの選択には渡さない(v2.9)
        // 追加ではドラッグ(DragHandler)に引き継げるよう、別の種類のハンドラーへの横取りは認める。
        // 移動では使わない(v2.8 の実機で確かめた動きのまま)
        TapHandler {
            enabled: plugin.editTool !== "move"
            acceptedDevices: PointerDevice.AllDevices
            gesturePolicy: TapHandler.WithinBounds
            grabPermissions: PointerHandler.CanTakeOverFromAnything | PointerHandler.ApprovesTakeOverByHandlersOfDifferentType
            onTapped: function (eventPoint, button) { plugin.tapAt(eventPoint.position); }
        }
        DragHandler {
            id: vertexDrag
            target: null
            enabled: plugin.editTool !== "delete"
            dragThreshold: 0
            acceptedDevices: PointerDevice.AllDevices
            grabPermissions: PointerHandler.CanTakeOverFromAnything
            onActiveChanged: {
                if (active) plugin.dragStart(centroid.pressPosition, centroid.position);
                else plugin.dragEnd();
            }
            onCentroidChanged: { if (active) plugin.dragMove(centroid.position); }
            onCanceled: plugin.log("Drag canceled")
        }
    }

    // 標準の Slider はつまみが小さく、地図の上で指・ペンが外れやすかった(v1.2 の実機)。
    // 高さを取り、帯のどこを触っても・なぞってもその位置の値になる自作のスライダー(v1.3)。
    // パネルのボタン。標準の Button / ToolButton はペンで押すと見た目は反応するのに
    // clicked が来なかった(v2.1、v2.2 で TapHandler を足しても同じ)。ペンで動いた
    // 自作スライダーと同じく、四角と TapHandler だけで作ったボタンにした(v2.3)。
    component PenButton: Rectangle {
        id: pb
        property string text: ""
        property bool highlighted: false
        property bool flat: false
        property real fontSize: 16
        signal clicked()
        implicitHeight: 44
        implicitWidth: Math.max(flat ? 44 : 72, lbl.implicitWidth + (flat ? 16 : 32))
        radius: height / 2
        readonly property color base: flat ? "transparent" : (highlighted ? Theme.mainColor : "#5a5a5a")
        color: tap.pressed ? (flat ? "#40ffffff" : Qt.darker(base, 1.3)) : base
        Label {
            id: lbl
            anchors.centerIn: parent
            text: pb.text
            color: "white"
            font.pixelSize: pb.fontSize
        }
        TapHandler {
            id: tap
            acceptedDevices: PointerDevice.AllDevices
            gesturePolicy: TapHandler.WithinBounds
            grabPermissions: PointerHandler.CanTakeOverFromAnything
            onTapped: pb.clicked()
        }
    }

    // パネル上部のモードのタブ(v2.9)。PenButton と同じく TapHandler で受け、ペンでも押せる
    component ModeTab: Item {
        id: mt
        property string text: ""
        property bool selected: false
        signal clicked()
        Layout.fillWidth: true
        Layout.fillHeight: true
        Label {
            anchors.centerIn: parent
            text: mt.text
            font.pixelSize: 17
            font.bold: mt.selected
            opacity: !mt.enabled ? 0.25 : mt.selected ? 1 : 0.55
        }
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            height: 4
            color: Theme.mainColor
            visible: mt.selected
        }
        Rectangle { anchors.fill: parent; color: "#20000000"; visible: mtTap.pressed }
        TapHandler {
            id: mtTap
            acceptedDevices: PointerDevice.AllDevices
            gesturePolicy: TapHandler.WithinBounds
            grabPermissions: PointerHandler.CanTakeOverFromAnything
            onTapped: mt.clicked()
        }
    }

    component BigSlider: Item {
        id: bs
        Layout.preferredHeight: 44
        property real from: 0
        property real to: 100
        property real stepSize: 1
        property real value: 0
        readonly property real knob: 14
        readonly property real ratio: (value - from) / (to - from)
        function setFromX(px) {
            var r = (px - knob) / Math.max(1, width - 2 * knob);
            r = Math.max(0, Math.min(1, r));
            value = Math.round((from + r * (to - from)) / stepSize) * stepSize;
        }
        property bool dragging: false
        function step(dir) { plugin.beginOp("step" + bs.toString() + dir); value = Math.max(from, Math.min(to, value + dir * stepSize)); }
        Rectangle {
            x: bs.knob; width: bs.width - 2 * bs.knob
            anchors.verticalCenter: parent.verticalCenter
            height: 6; radius: 3; color: "#9e9e9e"
        }
        Rectangle {
            x: bs.knob; width: (bs.width - 2 * bs.knob) * bs.ratio
            anchors.verticalCenter: parent.verticalCenter
            height: 6; radius: 3; color: Theme.mainColor
        }
        Rectangle {
            width: 2 * bs.knob; height: width; radius: width / 2
            x: (bs.width - 2 * bs.knob) * bs.ratio
            anchors.verticalCenter: parent.verticalCenter
            color: "white"; border.color: Theme.mainColor; border.width: 3
        }
        TapHandler {
            acceptedDevices: PointerDevice.AllDevices
            grabPermissions: PointerHandler.CanTakeOverFromAnything
            onTapped: function (ev) { plugin.beginOp(); bs.setFromX(ev.position.x); }
        }
        DragHandler {
            target: null
            dragThreshold: 0
            acceptedDevices: PointerDevice.AllDevices
            grabPermissions: PointerHandler.CanTakeOverFromAnything
            onActiveChanged: { if (!active) bs.dragging = false; }
            onCentroidChanged: {
                if (!active) return;
                if (!bs.dragging) { bs.dragging = true; plugin.beginOp(); }   // なぞり始めから離すまでで1回(1つ戻る用)
                bs.setFromX(centroid.position.x);
            }
        }
    }

    // ---- 設定パネル(画面の下。地図は見えたまま操作できる) ----------
    Popup {
        id: settingsPanel
        parent: mainWindow.contentItem
        modal: false
        dim: false
        closePolicy: Popup.NoAutoClose
        width: Math.min(mainWindow.width - 16, 480)
        x: (mainWindow.width - width) / 2
        y: mainWindow.height - height - 16
        padding: 12
        onAboutToShow: {
            plugin.paramsLoading = true;
            roundSlider.value = getVal("roundness", 150);
            thinSlider.value = thinIndexOf(getVal("thinPx", 3));
            spaceSlider.value = getVal("minSpacePx", 0);
            divSlider.value = getVal("divisions", 8);
            var md = getVal("mode", 0);
            plugin.toolMode = md === 1 ? "thin" : md === 2 ? "move" : md === 3 ? "xform" : "insert";
            scaleSlider.value = 100;   // 変形は毎回 100%・0° から
            rotSlider.value = 0;
            var et = getVal("editTool", 0);
            plugin.editTool = et === 1 ? "add" : et === 2 ? "delete" : "move";
            plugin.snapMode = Math.max(0, Math.min(2, getVal("snap", 0)));
            plugin.paramsLoading = false;
            plugin.tabTouched = false;
        }
        onOpened: { if (!startPreview()) close(); else { dimSelection(); turnOffPenSketch(); tellPenSketch(true); } }
        onClosed: { restoreSelection(); stopPreview(); tellPenSketch(false); }
        ColumnLayout {
            width: settingsPanel.availableWidth
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: tl("頂点調整 v2.25", "Vertex Tuner v2.25") +
                          (plugin.previewSel ? "  (" + plugin.previewSel.features.length + tl(" 件)", ")") : "")
                    font.bold: true
                    Layout.fillWidth: true
                }
                PenButton { text: tl("ログ", "Log"); fontSize: 13; implicitHeight: 32; onClicked: logDialog.open() }
            }
            // モードの切り替え。選んだモードの項目だけを出す。
            // 中の「移動・追加・削除」などのボタンと見分けやすいよう、文字だけのタブにした(v2.9、比較画像の案 A)
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 2; color: "#dddddd" }
                RowLayout {
                    anchors.fill: parent
                    spacing: 0
                    ModeTab { enabled: !plugin.pointSel; text: tl("挿入", "Insert"); selected: plugin.toolMode === "insert"; onClicked: plugin.switchMode("insert") }
                    ModeTab { enabled: !plugin.pointSel; text: tl("間引き", "Thin"); selected: plugin.toolMode === "thin"; onClicked: plugin.switchMode("thin") }
                    ModeTab { text: tl("変形", "Transform"); selected: plugin.toolMode === "xform"; onClicked: plugin.switchMode("xform") }
                    ModeTab { text: tl("編集", "Edit"); selected: plugin.toolMode === "move"; onClicked: plugin.switchMode("move") }
                }
            }
            // モードごとの項目。StackLayout は高い方に合わせるので、切り替えてもパネルの大きさが変わらない(v2.5)
            StackLayout {
                Layout.fillWidth: true
                currentIndex: plugin.toolMode === "xform" ? 3 : plugin.toolMode === "move" ? 2 : plugin.toolMode === "thin" ? 1 : 0
                ColumnLayout {
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: tl("丸み ", "Roundness ") + Math.round(roundSlider.value) + "%"; Layout.preferredWidth: 100 }
                        PenButton { text: "−"; flat: true; fontSize: 22; onClicked: roundSlider.step(-1) }
                        BigSlider {
                            id: roundSlider
                            Layout.fillWidth: true
                            from: 0; to: 200; stepSize: 10; value: 150
                            onValueChanged: { plugin.markTouched(); plugin.updatePreview(); }
                        }
                        PenButton { text: "+"; flat: true; fontSize: 22; onClicked: roundSlider.step(1) }
                    }
                    // 足す点どうしの最小間隔(画面の px)。0 = 使わない。元の頂点は減らさない(v2.6)
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: tl("最小間隔 ", "Min gap ") + Math.round(spaceSlider.value) + "px"; Layout.preferredWidth: 100 }
                        PenButton { text: "−"; flat: true; fontSize: 22; onClicked: spaceSlider.step(-1) }
                        BigSlider {
                            id: spaceSlider
                            Layout.fillWidth: true
                            from: 0; to: 40; stepSize: 2; value: 0
                            onValueChanged: { plugin.markTouched(); plugin.updatePreview(); }
                        }
                        PenButton { text: "+"; flat: true; fontSize: 22; onClicked: spaceSlider.step(1) }
                    }
                    // 1区間の分割数。ほかの項目とそろえてスライダーにした(v2.8)
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: tl("分割数 ", "Divisions ") + Math.round(divSlider.value); Layout.preferredWidth: 100 }
                        PenButton { text: "−"; flat: true; fontSize: 22; onClicked: divSlider.step(-1) }
                        BigSlider {
                            id: divSlider
                            Layout.fillWidth: true
                            from: 2; to: 32; stepSize: 1; value: 8
                            onValueChanged: { plugin.markTouched(); plugin.updatePreview(); }
                        }
                        PenButton { text: "+"; flat: true; fontSize: 22; onClicked: divSlider.step(1) }
                    }
                }
                ColumnLayout {
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: tl("間引き ", "Thin ") + plugin.thinPxOf(thinSlider.value) + "px"; Layout.preferredWidth: 100 }
                        PenButton { text: "−"; flat: true; fontSize: 22; onClicked: thinSlider.step(-1) }
                        BigSlider {
                            id: thinSlider
                            Layout.fillWidth: true
                            from: 0; to: 24; stepSize: 1; value: 7   // 目盛りの番号(thinPxOf で px に直す、v2.13)
                            onValueChanged: { plugin.markTouched(); plugin.updatePreview(); }
                        }
                        PenButton { text: "+"; flat: true; fontSize: 22; onClicked: thinSlider.step(1) }
                    }
                    Label {
                        text: tl("線からこの幅(画面上)以内の頂点を省く。始点と終点は残る。0 = 元の形と頂点を見るだけ",
                                 "Removes vertices within this distance (on screen) of the line. The ends are kept. 0 = just view the original shape and vertices")
                        font.pixelSize: 12; opacity: 0.7
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                    }
                    Item { Layout.fillHeight: true }
                }
                // 編集(v2.8 移動、v2.9 追加・削除・スナップ)
                ColumnLayout {
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        PenButton { Layout.fillWidth: true; text: tl("移動", "Move"); highlighted: plugin.editTool === "move"; onClicked: plugin.setEditTool("move") }
                        PenButton { Layout.fillWidth: true; enabled: !plugin.pointSel; opacity: enabled ? 1 : 0.4; text: tl("追加", "Add"); highlighted: plugin.editTool === "add"; onClicked: plugin.setEditTool("add") }
                        PenButton { Layout.fillWidth: true; enabled: !plugin.pointSel; opacity: enabled ? 1 : 0.4; text: tl("削除", "Delete"); highlighted: plugin.editTool === "delete"; onClicked: plugin.setEditTool("delete") }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Label { text: tl("スナップ", "Snap"); Layout.preferredWidth: 70 }
                        PenButton { Layout.fillWidth: true; fontSize: 14; text: tl("なし", "Off"); highlighted: plugin.snapMode === 0; onClicked: plugin.setSnapMode(0) }
                        PenButton { Layout.fillWidth: true; fontSize: 14; text: tl("表示レイヤ", "Visible"); highlighted: plugin.snapMode === 1; onClicked: plugin.setSnapMode(1) }
                        PenButton { Layout.fillWidth: true; fontSize: 14; text: tl("同一レイヤ", "Same layer"); highlighted: plugin.snapMode === 2; onClicked: plugin.setSnapMode(2) }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            text: plugin.editTool === "add" ? tl("中間点をタップかドラッグ", "Tap or drag a midpoint")
                                : plugin.editTool === "delete" ? tl("頂点をタップ", "Tap a vertex")
                                : tl("頂点をドラッグ", "Drag a vertex")
                            font.pixelSize: 12; opacity: 0.7
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
                // 変形(v2.18、#31): 拡大縮小と回転。基準は選択した地物全体の重心
                ColumnLayout {
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: tl("拡大 ", "Scale ") + Math.round(scaleSlider.value) + "%"; Layout.preferredWidth: 100 }
                        PenButton { text: "−"; flat: true; fontSize: 22; onClicked: scaleSlider.step(-1) }
                        BigSlider {
                            id: scaleSlider
                            Layout.fillWidth: true
                            from: 10; to: 300; stepSize: 1; value: 100
                            onValueChanged: { plugin.markTouched(); plugin.updatePreview(); }
                        }
                        PenButton { text: "+"; flat: true; fontSize: 22; onClicked: scaleSlider.step(1) }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: tl("回転 ", "Rotate ") + Math.round(rotSlider.value) + "°"; Layout.preferredWidth: 100 }
                        PenButton { text: "−"; flat: true; fontSize: 22; onClicked: rotSlider.step(-1) }
                        BigSlider {
                            id: rotSlider
                            Layout.fillWidth: true
                            from: -180; to: 180; stepSize: 1; value: 0
                            onValueChanged: { plugin.markTouched(); plugin.updatePreview(); }
                        }
                        PenButton { text: "+"; flat: true; fontSize: 22; onClicked: rotSlider.step(1) }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            text: tl("地物をドラッグで移動。基準は選択した地物全体の重心(赤い十字)。回転は時計回りが +",
                                     "Drag a feature to move. Around the centroid of all selected features (red cross). Clockwise is +")
                            font.pixelSize: 12; opacity: 0.7
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                // どのタブの操作も1回分ずつ戻す(v2.24。前は編集だけで、変形はリセットだった)
                PenButton {
                    text: tl("↶ 1つ戻る", "↶ Undo")
                    enabled: plugin.editHistory.length > 0
                    opacity: enabled ? 1 : 0.4
                    onClicked: plugin.undoEdit()
                }
                Item { Layout.fillWidth: true }
                PenButton { text: tl("キャンセル", "Cancel"); onClicked: settingsPanel.close() }
                PenButton {
                    text: tl("実行", "Run")
                    highlighted: true
                    onClicked: {
                        var mode = plugin.toolMode;
                        // 値は覚えて次に開いたときの初期値にする。「変えない」にしたタブの 0 は覚えない
                        if (mode === "insert" && !(plugin.neutralTabs.insert && (!plugin.tabTouched || Math.round(roundSlider.value) === 0))) {
                            setVal("roundness", Math.round(roundSlider.value));
                            setVal("divisions", Math.round(divSlider.value));
                            setVal("minSpacePx", Math.round(spaceSlider.value));
                        }
                        if (mode === "thin" && !(plugin.neutralTabs.thin && (!plugin.tabTouched || Math.round(thinSlider.value) === 0))) setVal("thinPx", plugin.thinPxOf(thinSlider.value));
                        // ポイントで「編集」に固定したときは、ライン・ポリゴン用に覚えたモードを変えない
                        if (!plugin.pointSel) setVal("mode", mode === "thin" ? 1 : mode === "move" ? 2 : mode === "xform" ? 3 : 0);
                        var sel = plugin.previewSel;
                        // 仮確定した形に今のタブの値をかけたものが最終の形(v2.22)。開いたときと変わった地物だけ保存する
                        var geoms = plugin.tabResultGeoms();
                        var movedSet = plugin.changedFeatures(geoms);
                        if (!movedSet) {
                            mainWindow.displayToast(tl("形を変更していません", "Nothing has been changed"));
                            return;
                        }
                        if (mode === "xform") plugin.log("Transform: scale=" + Math.round(scaleSlider.value) + "% rotate=" + plugin.xformAngle() + "deg move=" + plugin.xformOffset.map(plugin.fmtNum).join(","));
                        plugin.log("Operations before run: " + plugin.editHistory.length);
                        geoms = JSON.parse(JSON.stringify(geoms));   // 閉じると previewGeoms が空になるので写しておく
                        // ログ用(閉じる前に取る): 今のタブの値と、開いたときの頂点の数
                        var tol = mode === "thin" ? plugin.thinTolerance() : 0;
                        var minSp = mode === "insert" ? plugin.pxToMap(Math.round(spaceSlider.value)) : 0;
                        var before = plugin.origGeoms.map(function (g) { return g ? countVertices(buildWkt(g)) : 0; });
                        settingsPanel.close();
                        run(mode, Math.round(roundSlider.value), Math.round(divSlider.value), sel, tol, minSp, geoms, movedSet, before);
                    }
                }
            }
        }
    }

    Dialog {
        id: logDialog
        parent: mainWindow.contentItem
        modal: true
        width: mainWindow.width - 32
        height: mainWindow.height - 64
        x: 16; y: 32
        title: tl("ログ", "Log")
        onAboutToShow: logArea.text = envHeader() + "\n" + logLines.join("\n")
        ColumnLayout {
            anchors.fill: parent
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                TextArea { id: logArea; readOnly: true; selectByMouse: true; wrapMode: TextEdit.WrapAnywhere; font.pixelSize: 11 }
            }
            RowLayout {
                PenButton { text: tl("全てコピー", "Copy all"); onClicked: { logArea.selectAll(); logArea.copy(); logArea.deselect(); mainWindow.displayToast(tl("コピーしました", "Copied")); } }
                PenButton { text: tl("消去", "Clear"); onClicked: { logLines = []; logArea.text = ""; } }
                Item { Layout.fillWidth: true }
                PenButton { text: tl("閉じる", "Close"); onClicked: logDialog.close() }
            }
        }
    }

    // プラグインが読み直されるときも、選択の色を戻しておく
    Component.onDestruction: restoreSelection()

    // QField の編集モード(v2.16、Pen Sketch #16 と同じ方法)。stateMachine.state が "digitize" の間は
    // ボタンをグレーにして開かず、開いていたパネルは閉じる(キャンセルと同じ。実行していない変更は捨てる)。
    // 閲覧モードに戻っても、パネルは自動で開かない
    property var qfStateMachine: null
    property bool qfEditMode: false
    function attachStateMachine() {
        if (qfStateMachine) return;
        try { qfStateMachine = iface.findItemByObjectName("stateMachine"); } catch (e) {}
        if (qfStateMachine) onQfStateChanged();
        else log("stateMachine not found (no edit-mode graying)");
    }
    function onQfStateChanged() {
        var st = safe(function () { return qfStateMachine.state; });
        var editing = st === "digitize";
        if (editing !== qfEditMode) log("QField mode: " + st + (editing ? " -> button grayed out" : " -> button restored"));
        qfEditMode = editing;
        if (editing && settingsPanel.opened) {
            log("Panel closed (edit mode)" + (editHistory.length > 0 ? ", discarded " + editHistory.length + " edits" : ""));
            settingsPanel.close();
        }
    }
    Connections {
        target: plugin.qfStateMachine
        ignoreUnknownSignals: true
        function onStateChanged() { plugin.onQfStateChanged(); }
    }

    Component.onCompleted: {
        refreshLang();
        initStore();
        iface.addItemToPluginsToolbar(tunerButton);
        attachStateMachine();
        log("Vertex Tuner v2.25 loaded");
    }
}
