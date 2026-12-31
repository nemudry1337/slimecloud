import asyncio
import threading
import time
from io import BytesIO
import base64
from urllib.parse import quote_plus
from itertools import combinations

import numpy as np

from flask import Flask, request, Response, jsonify
from playwright.async_api import async_playwright
from PIL import Image, ImageChops, ImageEnhance, ImageFilter, ImageStat

HOST, PORT = "0.0.0.0", 5000
TOKEN = "0bKBf_g-ODuS50s493p1UmdOManovHX4"
HEX = "0123456789abcdef"

app = Flask(__name__)
browser = None
context = None
page = None
cdp = None
shot = {"data": None, "version": 0, "time": 0.0}  # newest picture from Chrome
MAX_FPS = 6        # less = cooler computer
IDLE_AFTER = 20    # seconds without requests before going to sleep
last_request = time.time()
sleeping = False
ADS = ["*.doubleclick.net", "*.googlesyndication.com", "*.google-analytics.com",
       "*.googletagmanager.com", "*.adnxs.com", "mc.yandex.ru", "an.yandex.ru"]

# Playwright lives in its own thread, so sound never waits for a picture
loop = asyncio.new_event_loop()
threading.Thread(target=loop.run_forever, daemon=True).start()
page_lock = threading.Lock()  # page actions run one at a time

sound = bytearray()
sound_ready = threading.Condition()
SOUND_MIN, SOUND_MAX = 16384, 96000  # samples (48000 = 1 second)


def run(coro):
    return asyncio.run_coroutine_threadsafe(coro, loop).result(60)
saved = {"palette": None}  # the palette is slow to compute, so it is reused
last_frame = (None, None)


@app.before_request
def check_token():
    global last_request, sleeping
    if request.path == "/ping":
        return None
    if request.headers.get("Authorization") != "Bearer " + TOKEN:
        return Response("Unauthorized", status=401)
    last_request = time.time()
    if sleeping and page:
        with page_lock:
            sleeping = False
            run(watch(page))


@app.errorhandler(Exception)
def on_error(exc):
    return Response(str(exc).splitlines()[0][:200] if str(exc) else "error", status=500, mimetype="text/plain")


# Collects the sound of <video>/<audio> elements as 48 kHz signed 8-bit mono,
# the format a CC speaker plays.
# asks YouTube for 240p: decoding video is what heats the computer most
LOW_VIDEO_JS = """
if (location.hostname.endsWith('youtube.com')) setInterval(() => {
  const player = document.getElementById('movie_player');
  if (player && player.setPlaybackQualityRange) player.setPlaybackQualityRange('small', 'small');
}, 3000);
"""

AUDIO_JS = """
(() => {
  let ctx, proc;
  const seen = new Set(), media = new Set();
  function hook(el) {
    try {
      if (!el.captureStream || el.paused) return;
      const stream = el.captureStream();
      const track = stream.getAudioTracks()[0];
      if (!track || seen.has(track.id)) return;
      if (!ctx) {
        ctx = new AudioContext({sampleRate: 48000});
        proc = ctx.createScriptProcessor(8192, 2, 1);
        proc.onaudioprocess = e => {
          const a = e.inputBuffer.getChannelData(0), b = e.inputBuffer.getChannelData(1);
          const out = new Uint8Array(a.length);
          for (let i = 0; i < a.length; i++) {
            const v = Math.max(-128, Math.min(127, Math.round((a[i] + b[i]) * 63.5)));
            out[i] = v & 255;
          }
          // keep quiet moments of a playing video, skip everything when paused
          if (![...media].some(m => !m.paused && !m.ended)) return;
          let text = '';
          for (let i = 0; i < out.length; i++) text += String.fromCharCode(out[i]);
          window.__slimePush(btoa(text));
        };
        proc.connect(ctx.destination);
      }
      ctx.resume();
      ctx.createMediaStreamSource(stream).connect(proc);
      seen.add(track.id);
      media.add(el);
    } catch (e) {}
  }
  document.addEventListener('playing', e => hook(e.target), true);
  setInterval(() => document.querySelectorAll('video,audio').forEach(hook), 500);
})();
"""


def push_sound(source, text):
    with sound_ready:
        sound.extend(base64.b64decode(text))
        del sound[:-SOUND_MAX]  # never fall far behind
        sound_ready.notify_all()


async def watch(new_page):
    """Chrome sends a picture only when the page changes (CDP screencast)."""
    global page, cdp
    page = new_page
    if cdp:
        try:
            await cdp.detach()
        except Exception:
            pass
    session = cdp = await context.new_cdp_session(new_page)
    shot["data"] = None

    async def ack(number):
        await asyncio.sleep(1 / MAX_FPS)  # Chrome waits, which limits the load
        try:
            await session.send("Page.screencastFrameAck", {"sessionId": number})
        except Exception:
            pass

    def got(event):
        if session is cdp:
            shot.update(data=base64.b64decode(event["data"]), time=time.time(),
                        version=shot["version"] + 1)
            loop.create_task(ack(event["sessionId"]))

    session.on("Page.screencastFrame", got)
    await session.send("Page.startScreencast",
                       {"format": "jpeg", "quality": 80, "maxWidth": 1600, "maxHeight": 1600})


async def sleeper():
    """Nobody is looking: pause videos and stop taking pictures."""
    global sleeping, cdp
    while True:
        await asyncio.sleep(5)
        if sleeping or time.time() - last_request < IDLE_AFTER:
            continue
        sleeping = True
        for f in page.frames:
            try:
                await f.evaluate("document.querySelectorAll('video,audio').forEach(m => m.pause())")
            except Exception:
                pass
        if cdp:
            session, cdp = cdp, None
            try:
                await session.detach()
            except Exception:
                pass


async def start():
    global browser, context
    play = await async_playwright().start()
    options = {"args": [
        "--autoplay-policy=no-user-gesture-required",
        # draw and decode video on the graphics card when possible
        "--enable-gpu", "--ignore-gpu-blocklist",
        # ads are never looked up, so they cost nothing
        "--host-resolver-rules=" + ", ".join("MAP %s 0.0.0.0" % host for host in ADS),
    ]}
    try:  # installed Chrome also plays MP4/AAC video
        browser = await play.chromium.launch(channel="chrome", **options)
    except Exception:
        browser = await play.chromium.launch(**options)
    context = await browser.new_context(viewport={"width": 640, "height": 400}, reduced_motion="reduce")
    await context.expose_binding("__slimePush", push_sound)
    await context.add_init_script(AUDIO_JS)
    await context.add_init_script(LOW_VIDEO_JS)
    loop.create_task(sleeper())
    first = await context.new_page()
    await watch(first)
    # links that open a new tab become the current page
    context.on("page", lambda p: loop.create_task(watch(p)))


def ensure_page():
    with page_lock:
        if page is None:
            run(start())
        elif page.is_closed() and context.pages:
            run(watch(context.pages[-1]))
    return page


def make_palette(image):
    """14 colours picked for this picture, plus fixed white (0) and black (15).

    k-means over the picture's colours. A colour weighs as the square root of its
    area, so small buttons and links still get their own palette places."""
    a = np.asarray(image, dtype=np.int64).reshape(-1, 3)
    keys = ((a[:, 0] >> 3) << 10) | ((a[:, 1] >> 3) << 5) | (a[:, 2] >> 3)
    _, group, count = np.unique(keys, return_inverse=True, return_counts=True)
    group = group.reshape(-1)
    points = np.stack([np.bincount(group, a[:, i]) for i in range(3)], 1) / count[:, None]
    weight = np.sqrt(count)
    w = np.array([2.0, 4.0, 3.0])

    def dist(centres):
        return (((points[:, None, :] - centres[None, :, :]) ** 2) * w).sum(2)

    centres = np.array([(255, 255, 255), (0, 0, 0)], dtype=float)
    error = dist(centres).min(1)
    # start: keep taking the colour that is worst served so far
    while len(centres) < 16:
        new = points[np.argmax(error * weight)][None, :]
        centres = np.vstack([centres, new])
        error = np.minimum(error, dist(new)[:, 0])

    for _ in range(5):
        near = dist(centres).argmin(1)
        total = np.bincount(near, weight, 16)
        sums = np.stack([np.bincount(near, points[:, i] * weight, 16) for i in range(3)], 1)
        move = total > 0
        move[:2] = False
        centres[move] = sums[move] / total[move, None]

    colours = [tuple(int(v) for v in c) for c in np.rint(centres)]
    return [colours[0]] + colours[2:] + [colours[1]]


def get_palette(image):
    """Reuse the palette until the picture changes a lot, or for 3 seconds."""
    small = image.resize((24, 16))
    if saved["palette"]:
        age = time.time() - saved["time"]
        change = sum(ImageStat.Stat(ImageChops.difference(small, saved["small"])).mean) / 3
        # a steady palette means no colour flicker
        if change < 12 and (age < 8 or change < 2):
            return saved["palette"]
    saved.update(palette=make_palette(image), small=small, time=time.time())
    return saved["palette"]


HEX_BYTES = np.frombuffer(HEX.encode(), dtype=np.uint8)
PAIRS = list(combinations(range(6), 2)) + [(i, i) for i in range(6)]
FIRST, SECOND = (np.array(v) for v in zip(*PAIRS))


def encode(image):
    """Binary frame: palette line, then for every screen row the three strings
    term.blit needs (characters, text colours, background colours)."""
    palette = get_palette(image)
    a = np.asarray(image, dtype=np.float32)
    rows, cols = a.shape[0] // 3, a.shape[1] // 2
    cells = a.reshape(rows, 3, cols, 2, 3).transpose(0, 2, 1, 3, 4).reshape(rows * cols, 6, 3)
    weights = np.array([2, 4, 3], dtype=np.float32)
    # distance from each of the 6 subpixels to each of the 16 colours
    colours = np.array(palette, dtype=np.float32)
    dist = ((cells * cells) @ weights)[:, :, None] - 2 * (cells @ (colours * weights).T)
    dist += (colours * colours) @ weights
    near = dist.argmin(2)
    # pick the 2 colours per cell that lose the least; only cells whose
    # subpixels differ need the search
    one = near[:, 0].copy()
    two = one.copy()
    mixed = np.flatnonzero((near != near[:, :1]).any(1))
    if mixed.size:
        n = near[mixed]
        sub = np.take_along_axis(dist[mixed], np.repeat(n[:, None, :], 6, axis=1), axis=2)
        best = np.minimum(sub[:, :, FIRST], sub[:, :, SECOND]).sum(1).argmin(1)
        row = np.arange(mixed.size)
        one[mixed], two[mixed] = n[row, FIRST[best]], n[row, SECOND[best]]
    index = np.arange(rows * cols)
    use_two = dist[index, :, two] < dist[index, :, one]
    colour = np.where(use_two, two[:, None], one[:, None])
    # teletext characters: the bottom right subpixel is always the background
    back = colour[:, 5]
    other = colour[:, :5] != back[:, None]
    chars = (128 + (other * (1 << np.arange(5))).sum(1)).astype(np.uint8).reshape(rows, cols)
    front = np.where(back == one, two, one)
    front = HEX_BYTES[front].reshape(rows, cols)
    back = HEX_BYTES[back].reshape(rows, cols)
    lines = ["".join("%02x%02x%02x" % c for c in palette).encode()]
    for y in range(rows):
        lines += [chars[y].tobytes(), front[y].tobytes(), back[y].tobytes()]
    return b"\n".join(lines)


@app.get("/audio")
def audio():
    with sound_ready:
        sound_ready.wait_for(lambda: len(sound) >= SOUND_MIN, timeout=1)
        data = b""
        if len(sound) >= SOUND_MIN:
            data = bytes(sound[:SOUND_MIN])
            del sound[:SOUND_MIN]
    return Response(data, mimetype="application/octet-stream")


# the CC font has no Cyrillic, so page texts are spelled with Latin letters
TRANSLIT = str.maketrans(dict(zip(
    "\u0430\u0431\u0432\u0433\u0434\u0435\u0451\u0436\u0437\u0438\u0439\u043a\u043b\u043c\u043d\u043e\u043f\u0440\u0441\u0442\u0443\u0444\u0445\u0446\u0447\u0448\u0449\u044a\u044b\u044c\u044d\u044e\u044f\u0456\u0457\u0454\u0491",
    "a b v g d e e zh z i y k l m n o p r s t u f h ts ch sh sch _ y ' e yu ya i yi ye g".split())))
TRANSLIT.update({ord(chr(k).upper()): v.capitalize() for k, v in list(TRANSLIT.items())})
TRANSLIT[ord("_")] = "_"


def plain(text):
    text = " ".join(str(text).split()).translate(TRANSLIT)
    return text.encode("ascii", "ignore").decode()[:80]


# numbers every visible link, button and field so the computer can list them
ELEMENTS_JS = """
() => {
  document.querySelectorAll('[data-slime]').forEach(e => e.removeAttribute('data-slime'));
  const all = document.querySelectorAll(
    'input:not([type=hidden]), textarea, a[href], button, select, [role=button], [role=link], [role=tab]');
  const found = [], seen = new Set();
  for (const el of all) {
    const r = el.getBoundingClientRect(), style = getComputedStyle(el);
    if (r.width < 2 || r.height < 2 || style.visibility === 'hidden') continue;
    const tag = el.tagName;
    const field = tag === 'TEXTAREA' || (tag === 'INPUT' &&
      !['button', 'submit', 'checkbox', 'radio', 'image', 'reset'].includes(el.type));
    const label = (el.getAttribute('aria-label') || el.innerText || el.placeholder || el.title ||
      el.value || el.querySelector('img')?.alt || el.name || '').trim();
    if (!label && !field) continue;
    const key = label + '|' + (el.href || found.length);
    if (seen.has(key)) continue;
    seen.add(key);
    // fields first, then what is on screen now, then the rest of the page
    const onScreen = r.bottom > 0 && r.top < innerHeight;
    found.push({el, label: label || 'text field', kind: field ? 'I' : (el.href ? 'L' : 'B'),
                rank: field ? 0 : (onScreen ? 1 : 2)});
  }
  found.sort((a, b) => a.rank - b.rank);
  return found.slice(0, 200).map((item, i) => {
    item.el.setAttribute('data-slime', i);
    return [item.kind, item.label.slice(0, 120)];
  });
}
"""


@app.get("/elements")
def elements():
    p = ensure_page()
    with page_lock:
        lines = [plain(run(p.title())) or plain(p.url)]
        lines += [kind + plain(label) for kind, label in run(p.evaluate(ELEMENTS_JS))]
    return Response("\n".join(lines), mimetype="text/plain")


async def search(p, text):
    box = p.locator("input[name=search_query], input[type=search], input[name=q], "
                    "textarea[name=q], [role=searchbox]").filter(visible=True)
    if await box.count():
        await box.first.fill(text)
        await box.first.press("Enter")
    else:
        await p.goto("https://duckduckgo.com/?q=" + quote_plus(text), wait_until="domcontentloaded")


@app.get("/ping")
def ping():
    return jsonify(status="online")


@app.post("/open")
def open_page():
    url = str((request.get_json(silent=True) or {}).get("url", "")).strip()
    if not url.startswith(("http://", "https://")):
        return Response("URL must start with http:// or https://", status=400)
    p = ensure_page()
    with page_lock:
        with sound_ready:
            sound.clear()
        run(p.goto(url, wait_until="domcontentloaded", timeout=45000))
    return Response("ok")


@app.post("/act")
def act():
    d = request.get_json(silent=True) or {}
    p = ensure_page()
    with page_lock:
        run(do_act(p, d))
    return Response("ok")


async def do_act(p, d):
    size = p.viewport_size
    kind = d.get("type")
    if kind == "click":
        await p.mouse.click(float(d["x"]) * size["width"], float(d["y"]) * size["height"])
    elif kind == "scroll":
        await p.mouse.move(size["width"] / 2, size["height"] / 2)
        await p.mouse.wheel(0, int(d["dir"]) * size["height"] // 3)
    elif kind == "text":
        await p.keyboard.type(str(d["text"]))
    elif kind == "key":
        await p.keyboard.press(str(d["key"]))
    elif kind in ("pick", "fill"):
        el = p.locator('[data-slime="%d"]' % int(d["id"])).first
        if kind == "fill":
            await el.fill(str(d["text"]), timeout=4000)
            await el.press("Enter")
        else:
            try:
                await el.click(timeout=3000)
            except Exception:  # something covers it
                await el.evaluate("e => e.click()", timeout=3000)
    elif kind == "search":
        await search(p, str(d["text"]))
    elif kind == "play":
        await p.evaluate("() => { const v = document.querySelector('video, audio');"
                   " if (v) { v.paused ? v.play() : v.pause(); } }")
    elif kind == "back":
        await p.go_back(wait_until="domcontentloaded", timeout=45000)


def picture(p, size):
    """The newest picture of the page and its number."""
    with page_lock:
        if p.viewport_size != size:
            shot["data"] = None
            run(p.set_viewport_size(size))
    deadline = time.time() + 1
    while shot["data"] is None and time.time() < deadline:
        time.sleep(0.02)
    # safety net in case Chrome stopped sending
    if shot["data"] is None or time.time() - shot["time"] > 3:
        data = run(p.screenshot(type="jpeg", quality=90))
        shot.update(time=time.time())
        if data != shot["data"]:
            shot.update(data=data, version=shot["version"] + 1)
    return shot["data"], shot["version"]


@app.get("/frame")
def frame():
    global last_frame
    cols = max(10, min(200, int(request.args.get("w", 51))))
    rows = max(5, min(100, int(request.args.get("h", 18))))
    view = max(320, min(1600, int(request.args.get("vw", 640))))
    full = request.args.get("full")
    p = ensure_page()
    w, h = cols * 2, rows * 3
    # subpixels are square, so the browser window gets the screen's shape
    size = {"width": view, "height": max(200, round(view * h / w))}
    data, version = picture(p, size)
    key = (version, w, h, view)
    # the page did not change: nothing to compute at all
    if key == last_frame[0] and not full:
        return Response("same", mimetype="text/plain")
    image = Image.open(BytesIO(data)).convert("RGB").resize((w, h), Image.Resampling.LANCZOS)
    image = ImageEnhance.Contrast(image).enhance(1.15)
    image = image.filter(ImageFilter.UnsharpMask(radius=0.8, percent=110, threshold=2))
    text = encode(image)
    same = text == last_frame[1] and not full
    last_frame = (key, text)
    if same:
        return Response("same", mimetype="text/plain")
    return Response(text, mimetype="application/octet-stream")


if __name__ == "__main__":
    print("Slime Bridge. Keep this window open while using Minecraft.")
    app.run(host=HOST, port=PORT, threaded=True)
