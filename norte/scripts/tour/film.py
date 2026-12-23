"""Films the tour from the real screens. Run from anywhere:  python3 norte/scripts/tour/film.py
Needs Playwright and ffmpeg. Writes docs/images/norte-tour.mp4 and .gif.
With seconds as arguments it only saves stills to /tmp:  film.py 3 8.5 17
Put "install" first for the guide to installing on a Mac:  film.py install [seconds]
"""
import functools, http.server, json, multiprocessing as mp, os, pathlib, subprocess, sys, tempfile, threading
from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parents[3]
NAME = "install" if "install" in sys.argv else "tour"
SECONDS = {"tour": 45, "install": 38}
FPS, SCALE = 30, 1.5
STATS = {"2026-11": {"activeDays": [2,3,4,5,6,9,10,12,13,16,17,18,20,24,25,26,27,30], "sessions": {"started": 34, "completed": 27, "stoppedEarly": 7, "plannedMin": 1400},
  "nudges": {"drift": 21, "stuck": 6, "pause": 9}, "snoozes": 3, "plans": {"made": 17, "skipped": 1, "goals": 41}, "closes": {"count": 14, "goalsDone": 29, "withNextStep": 12}, "prompts": {"morning": 18, "close": 14}}}
# A small stand-in for Chrome, so the real pages run with sample data and a clock we control.
MOCK = """(() => { const top = window.top, T0 = new Date(2026, 11, 1, 10).getTime(), D = Date;
  top.__S ??= { prefs: { name: 'Ana', textSize: 1 }, stats: %s, focused: { date: '2026-12-01', minutes: 25, sessions: 1 } }; top.__off ??= 0;
  window.Date = class extends D { constructor(...a) { a.length ? super(...a) : super(T0 + top.__off); } static now() { return T0 + top.__off; } };
  const S = top.__S, clear = () => { top.__L = null; }, day = '2026-12-01', say = { nudgeBack: clear, plan: (m) => { S.plan = { date: day, goals: m.goals.filter(Boolean).map((text) => ({ text, done: false })), closed: false }; },
    start: (m) => { S.session = { task: m.task, minutes: m.minutes, endsAt: Date.now() + m.minutes * 6e4 }; } };
  window.chrome = { storage: { local: { get: async () => structuredClone(S), set: async () => {}, remove: async () => {} }, session: { get: async () => ({ last: top.__L }) }, onChanged: { addListener() {} } },
    runtime: { sendMessage: async (m) => { say[m.type]?.(m); return {}; }, getURL: (x) => x, openOptionsPage() {} } };
  if (window !== top) window.setInterval = () => 0;   // the film moves the clock
  // the panel redraws after an action, so a cancelled action is a safe way to ask for a redraw
  window.__again = async () => { document.getElementById('closeCancel').click(); };
  addEventListener('DOMContentLoaded', () => { if (window !== top) document.head.insertAdjacentHTML('beforeend', '<style>*{transition:none!important} html{overflow:hidden}</style>'); });
})()""" % json.dumps(STATS)

def page(p, port, name=NAME):
    b = p.chromium.launch()
    g = b.new_page(viewport={"width": 1280, "height": 720}, device_scale_factor=SCALE, color_scheme="light")
    g.on("pageerror", lambda e: print("page error:", e))
    g.add_init_script(MOCK)
    g.goto(f"http://127.0.0.1:{port}/norte/scripts/tour/{name}.html")
    g.wait_for_function("window.ready"); g.wait_for_timeout(800)
    return g

def part(a, b, port, out, name):
    with sync_playwright() as p:
        g = page(p, port, name)
        g.evaluate("async ([n, f]) => { for (let i = 0; i < n; i++) await seek(i / f) }", [a, FPS])
        ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "image2pipe", "-c:v", "mjpeg", "-framerate", str(FPS), "-i", "-", "-c:v", "libx264", "-crf", "20", "-preset", "medium", "-tune", "animation", "-pix_fmt", "yuv420p", "-vf", "scale=out_range=tv", out], stdin=subprocess.PIPE)
        for i in range(a, b):
            g.evaluate("t => seek(t)", i / FPS); ff.stdin.write(g.screenshot(type="jpeg", quality=92))
        ff.stdin.close(); ff.wait()

if __name__ == "__main__":
    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *a): pass
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=str(ROOT)))
    threading.Thread(target=srv.serve_forever, daemon=True).start(); port = srv.server_port
    times = [float(a) for a in sys.argv[1:] if a != NAME]
    if times:
        with sync_playwright() as p:
            g = page(p, port); i = 0
            for t in times:
                n = int(t * FPS); g.evaluate("async ([i, n, f]) => { for (; i <= n; i++) await seek(i / f) }", [i, n, FPS]); i = n + 1
                g.screenshot(path=f"/tmp/tour-{t:05.1f}.jpg", type="jpeg", quality=90)
    else:
        tmp = tempfile.mkdtemp(); n = SECONDS[NAME] * FPS; w = 2; cuts = [n * i // w for i in range(w + 1)]
        ps = [mp.get_context("spawn").Process(target=part, args=(cuts[i], cuts[i + 1], port, f"{tmp}/{i}.mp4", NAME)) for i in range(w)]
        [x.start() for x in ps]; [x.join() for x in ps]
        pathlib.Path(f"{tmp}/l.txt").write_text("".join(f"file '{tmp}/{i}.mp4'\n" for i in range(w)))
        mp4 = ROOT / f"docs/images/norte-{NAME}.mp4"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{tmp}/l.txt", "-c", "copy", "-movflags", "+faststart", str(mp4)], check=True)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(mp4), "-vf", "fps=10,scale=760:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=48[p];[b][p]paletteuse=dither=none:diff_mode=rectangle", str(mp4.with_suffix(".gif"))], check=True)
