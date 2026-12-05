<!DOCTYPE html>
<html lang="ja">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="robots" content="noindex,nofollow">
<meta name="referrer" content="no-referrer">
<meta name="theme-color" content="#1b1d2a">
<title>みんなのアルバム</title>
<style>
  :root { --bg:#14151f; --card:#1f2130; --fg:#f3f1ea; --sub:#a9a6b8; --acc:#f2b84b; --ng:#ff7a7a; }
  * { box-sizing:border-box; -webkit-tap-highlight-color:transparent; }
  html,body { margin:0; background:var(--bg); color:var(--fg); font-family:-apple-system,BlinkMacSystemFont,"Hiragino Sans","Noto Sans JP",sans-serif; }
  header { position:sticky; top:0; z-index:5; padding:calc(env(safe-area-inset-top) + 12px) 16px 10px; background:rgba(20,21,31,.92); backdrop-filter:blur(8px); }
  h1 { margin:0; font-size:20px; letter-spacing:.02em; }
  .meta { margin-top:2px; font-size:13px; color:var(--sub); }
  main { padding:4px 4px 140px; }
  .grid { display:grid; grid-template-columns:repeat(3,1fr); gap:3px; }
  @media (min-width:700px){ .grid { grid-template-columns:repeat(5,1fr); } }
  .tile { position:relative; aspect-ratio:1; background:var(--card); overflow:hidden; border:0; padding:0; cursor:pointer; }
  .tile img { width:100%; height:100%; object-fit:cover; display:block; }
  .tile .noimg { position:absolute; inset:0; display:flex; align-items:center; justify-content:center; color:var(--sub); font-size:12px; }
  .tile .play { position:absolute; right:6px; bottom:6px; background:rgba(0,0,0,.6); color:#fff; font-size:11px; padding:2px 6px; border-radius:10px; }
  .empty { text-align:center; color:var(--sub); padding:60px 20px; line-height:1.8; }
  .bar { position:fixed; left:0; right:0; bottom:0; z-index:6; padding:12px 16px calc(env(safe-area-inset-bottom) + 12px); background:linear-gradient(transparent,rgba(20,21,31,.96) 30%); }
  .btn { display:block; width:100%; border:0; border-radius:14px; padding:16px; font-size:18px; font-weight:700; background:var(--acc); color:#2a1d00; cursor:pointer; }
  .btn:disabled { opacity:.5; }
  .prog { margin-bottom:8px; font-size:13px; color:var(--sub); display:none; }
  .prog .track { height:6px; background:#333647; border-radius:3px; overflow:hidden; margin-top:4px; }
  .prog .fill { height:100%; width:0; background:var(--acc); transition:width .2s; }
  .msg { font-size:13px; color:var(--ng); margin-bottom:6px; white-space:pre-line; }
  .viewer { position:fixed; inset:0; z-index:10; background:#000; display:none; flex-direction:column; }
  .viewer.on { display:flex; }
  .stage { flex:1; display:flex; align-items:center; justify-content:center; overflow:hidden; touch-action:pan-y; }
  .stage img, .stage video { max-width:100%; max-height:100%; }
  .vbar { display:flex; gap:8px; padding:10px 12px calc(env(safe-area-inset-bottom) + 10px); background:#111; }
  .vbar button { flex:1; border:0; border-radius:10px; padding:13px 6px; font-size:15px; background:#2a2c3a; color:#fff; cursor:pointer; }
  .vbar .save { background:var(--acc); color:#2a1d00; font-weight:700; }
  .vtop { padding:calc(env(safe-area-inset-top) + 8px) 14px 8px; font-size:12px; color:#aaa; background:#111; }
  .ng { padding:80px 24px; text-align:center; line-height:1.9; color:var(--sub); }
</style>
</head>
<body>
<header>
  <h1 id="title">みんなのアルバム</h1>
  <div class="meta" id="meta">読み込み中…</div>
</header>
<main>
  <div class="grid" id="grid"></div>
  <div class="empty" id="empty" hidden>まだ写真・動画がありません。<br>下のボタンから最初の1枚をどうぞ。</div>
</main>
<div class="bar" id="bar">
  <div class="msg" id="msg"></div>
  <div class="prog" id="prog"><span id="progText"></span><div class="track"><div class="fill" id="progFill"></div></div></div>
  <button class="btn" id="pick">＋ 写真・動画を追加</button>
  <input type="file" id="file" accept="image/*,video/*" multiple hidden>
</div>

<div class="viewer" id="viewer">
  <div class="vtop" id="vinfo"></div>
  <div class="stage" id="stage"></div>
  <div class="vbar">
    <button id="vprev">‹ 前</button>
    <button class="save" id="vsave">保存</button>
    <button id="vnext">次 ›</button>
    <button id="vclose">閉じる</button>
  </div>
</div>

<script>
const SB_URL = "__SB_URL__";
const SB_KEY = "__SB_KEY__";
const BUCKET = "minna-album";
const MAX = 50 * 1024 * 1024;

const hp = new URLSearchParams(location.hash.slice(1));
const KEY = hp.get("k") || "";
const TITLE = hp.get("t") || "みんなのアルバム";
const $ = id => document.getElementById(id);
document.title = TITLE;
$("title").textContent = TITLE;

if (!/^[A-Za-z0-9_-]{20,}$/.test(KEY)) {
  document.body.innerHTML = '<div class="ng">このリンクは開けません。<br>LINEで届いたリンクをそのまま開いてください。</div>';
  throw new Error("no key");
}

const pub = p => `${SB_URL}/storage/v1/object/public/${BUCKET}/${p.split("/").map(encodeURIComponent).join("/")}`;
let items = [];

async function load() {
  try {
    const r = await fetch(`${SB_URL}/rest/v1/rpc/minna_album_list`, {
      method: "POST",
      headers: { apikey: SB_KEY, "Content-Type": "application/json" },
      body: JSON.stringify({ p_key: KEY })
    });
    if (!r.ok) throw new Error(r.status);
    const rows = await r.json();
    const map = {};
    for (const o of rows) {
      const m = o.name.match(/^[^/]+\/(o|t)\/([^./]+)\.?(.*)$/);
      if (!m) continue;
      const it = map[m[2]] || (map[m[2]] = { id: m[2] });
      if (m[1] === "o") { it.orig = o.name; it.mime = o.mimetype || ""; it.at = o.created_at; it.size = o.size; }
      else it.thumb = o.name;
    }
    const next = Object.values(map).filter(x => x.orig).sort((a, b) => b.at.localeCompare(a.at));
    if (next.length !== items.length || next.some((x, i) => x.id !== items[i].id || x.thumb !== items[i].thumb)) {
      items = next; render();
    }
    const nv = items.filter(x => x.mime.startsWith("video")).length;
    $("meta").textContent = `写真 ${items.length - nv}枚・動画 ${nv}本`;
  } catch (e) {
    $("meta").textContent = "読み込めませんでした（電波を確かめて再読み込み）";
  }
}

function render() {
  const g = $("grid"); g.innerHTML = "";
  $("empty").hidden = items.length > 0;
  items.forEach((it, i) => {
    const b = document.createElement("button");
    b.className = "tile";
    const isV = it.mime.startsWith("video");
    if (it.thumb || !isV) {
      const im = document.createElement("img");
      im.loading = "lazy"; im.alt = "";
      im.src = pub(it.thumb || it.orig);
      b.appendChild(im);
    } else {
      b.innerHTML = '<div class="noimg">動画</div>';
    }
    if (isV) { const s = document.createElement("span"); s.className = "play"; s.textContent = "▶ 動画"; b.appendChild(s); }
    b.onclick = () => openV(i);
    g.appendChild(b);
  });
}

/* ---------- 追加 ---------- */
$("pick").onclick = () => $("file").click();
$("file").onchange = async e => {
  const files = [...e.target.files]; e.target.value = "";
  if (!files.length) return;
  $("msg").textContent = "";
  const ok = files.filter(f => f.size <= MAX);
  const big = files.filter(f => f.size > MAX);
  const errs = big.map(f => `・${f.name}：大きすぎます（${(f.size/1048576).toFixed(0)}MB。上限50MB。動画は短く切ってから）`);
  if (ok.length) {
    $("pick").disabled = true;
    const total = ok.reduce((s, f) => s + f.size, 0);
    const done = new Array(ok.length).fill(0);
    let n = 0;
    const show = () => {
      const p = done.reduce((s, x) => s + x, 0) / total;
      $("prog").style.display = "block";
      $("progText").textContent = `送信中 ${n}/${ok.length}（画面を閉じずにお待ちください）`;
      $("progFill").style.width = (p * 100).toFixed(1) + "%";
    };
    show();
    let idx = 0;
    const worker = async () => {
      while (idx < ok.length) {
        const i = idx++, f = ok[i];
        try {
          await sendOne(f, x => { done[i] = x * f.size; show(); });
        } catch (err) { errs.push(`・${f.name}：送れませんでした（${err.message}）`); }
        done[i] = f.size; n++; show();
        load();
      }
    };
    await Promise.all([worker(), worker()]);
    $("pick").disabled = false;
    $("prog").style.display = "none";
  }
  $("msg").textContent = errs.length ? errs.join("\n") : "";
  load();
};

function newId() {
  const r = crypto.getRandomValues(new Uint8Array(5));
  return Date.now().toString(36) + [...r].map(x => x.toString(36).padStart(2, "0")).join("");
}

async function sendOne(f, onProg) {
  const id = newId();
  const isV = (f.type || "").startsWith("video");
  let ext = (f.name.split(".").pop() || "").toLowerCase().replace(/[^a-z0-9]/g, "");
  if (!ext || ext.length > 5) ext = isV ? "mp4" : "jpg";
  const type = f.type || (isV ? "video/mp4" : "image/jpeg");
  await put(`${KEY}/o/${id}.${ext}`, f, type, onProg);
  try {
    const t = isV ? await videoThumb(f) : await imageThumb(f);
    if (t) await put(`${KEY}/t/${id}.jpg`, t, "image/jpeg");
  } catch (_) { /* 縮小版が作れなくても本体は送れている */ }
}

function put(path, body, type, onProg) {
  return new Promise((res, rej) => {
    const x = new XMLHttpRequest();
    x.open("POST", `${SB_URL}/storage/v1/object/${BUCKET}/${path}`);
    x.setRequestHeader("apikey", SB_KEY);
    x.setRequestHeader("Content-Type", type);
    x.setRequestHeader("x-upsert", "false");
    x.setRequestHeader("cache-control", "31536000");
    if (onProg) x.upload.onprogress = e => e.lengthComputable && onProg(e.loaded / e.total);
    x.onload = () => (x.status < 300 ? res() : rej(new Error("HTTP " + x.status)));
    x.onerror = () => rej(new Error("通信エラー"));
    x.send(body);
  });
}

function toJpeg(src, w, h) {
  const s = Math.min(1, 640 / Math.max(w, h));
  const c = document.createElement("canvas");
  c.width = Math.round(w * s); c.height = Math.round(h * s);
  c.getContext("2d").drawImage(src, 0, 0, c.width, c.height);
  return new Promise(r => c.toBlob(r, "image/jpeg", 0.75));
}
function imageThumb(f) {
  return new Promise((res, rej) => {
    const u = URL.createObjectURL(f), im = new Image();
    im.onload = async () => { const b = await toJpeg(im, im.naturalWidth, im.naturalHeight); URL.revokeObjectURL(u); res(b); };
    im.onerror = () => { URL.revokeObjectURL(u); rej(new Error("thumb")); };
    im.src = u;
  });
}
function videoThumb(f) {
  return new Promise((res, rej) => {
    const u = URL.createObjectURL(f), v = document.createElement("video");
    v.muted = true; v.playsInline = true; v.preload = "auto";
    const fin = b => { URL.revokeObjectURL(u); res(b); };
    const to = setTimeout(() => fin(null), 8000);
    v.onloadeddata = () => { v.currentTime = Math.min(0.5, (v.duration || 1) / 2); };
    v.onseeked = async () => { clearTimeout(to); try { fin(await toJpeg(v, v.videoWidth, v.videoHeight)); } catch (_) { fin(null); } };
    v.onerror = () => { clearTimeout(to); fin(null); };
    v.src = u;
  });
}

/* ---------- 見る・保存 ---------- */
let cur = -1;
function openV(i) {
  cur = i; const it = items[i];
  const st = $("stage"); st.innerHTML = "";
  if (it.mime.startsWith("video")) {
    const v = document.createElement("video");
    v.src = pub(it.orig); v.controls = true; v.playsInline = true; v.preload = "metadata";
    if (it.thumb) v.poster = pub(it.thumb);
    st.appendChild(v);
  } else {
    const im = document.createElement("img"); im.src = pub(it.orig); im.alt = ""; st.appendChild(im);
  }
  const d = new Date(it.at);
  $("vinfo").textContent = `${i + 1} / ${items.length}　${d.getHours()}:${String(d.getMinutes()).padStart(2, "0")}　${(it.size/1048576).toFixed(1)}MB`;
  $("viewer").classList.add("on");
  history.state?.v || history.pushState({ v: 1 }, "", location.href);
}
function closeV() { $("stage").innerHTML = ""; $("viewer").classList.remove("on"); cur = -1; }
$("vclose").onclick = () => history.back();
window.onpopstate = () => { if (cur >= 0) closeV(); };
$("vprev").onclick = () => cur > 0 && openV(cur - 1);
$("vnext").onclick = () => cur < items.length - 1 && openV(cur + 1);
let sx = null;
$("stage").addEventListener("touchstart", e => { sx = e.touches[0].clientX; }, { passive: true });
$("stage").addEventListener("touchend", e => {
  if (sx == null) return; const dx = e.changedTouches[0].clientX - sx; sx = null;
  if (Math.abs(dx) > 60) (dx < 0 ? $("vnext") : $("vprev")).click();
});
$("vsave").onclick = async () => {
  const it = items[cur]; if (!it) return;
  const btn = $("vsave"); btn.disabled = true; btn.textContent = "準備中…";
  try {
    const r = await fetch(pub(it.orig)); const blob = await r.blob();
    const name = it.orig.split("/").pop();
    const file = new File([blob], name, { type: blob.type || it.mime });
    if (navigator.canShare && navigator.canShare({ files: [file] })) {
      await navigator.share({ files: [file] });
    } else {
      const a = document.createElement("a"); a.href = URL.createObjectURL(blob); a.download = name;
      document.body.appendChild(a); a.click(); a.remove();
    }
  } catch (e) {
    if (e.name !== "AbortError") window.open(pub(it.orig), "_blank");
  } finally { btn.disabled = false; btn.textContent = "保存"; }
};

load();
setInterval(() => document.visibilityState === "visible" && cur < 0 && load(), 20000);
</script>
</body>
</html>
