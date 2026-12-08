"""Turns a Godot Web export into a folder that can be served by GitHub Pages.

Godot 4.2 needs COOP/COEP headers for its threads, which GitHub Pages cannot
send, so we register coi-serviceworker.js from the page itself.

Browsers only grant pointer lock inside a user gesture, so the game starts with
a free cursor. We add a small "click to play" overlay that disappears as soon as
the player clicks into the canvas.

Usage: python tools/web/postprocess.py <export_dir> <output_dir>
"""

import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SW_SRC = os.path.join(HERE, "coi-serviceworker.js")

HEAD_INJECT = '  <script src="coi-serviceworker.js"></script>\n'

HINT_HTML = """<style>
  #play-hint {
    position: fixed; inset: 0; z-index: 10;
    display: flex; align-items: center; justify-content: center;
    font: 600 20px/1.5 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
    color: #fff; text-align: center;
    background: rgba(8, 12, 20, 0.55);
    pointer-events: none;
    transition: opacity 0.35s ease;
  }
  #play-hint.hidden { opacity: 0; }
  #play-hint span {
    padding: 0.6em 1.2em; border-radius: 12px;
    background: rgba(0, 0, 0, 0.5);
    border: 1px solid rgba(255, 255, 255, 0.25);
    box-shadow: 0 8px 30px rgba(0, 0, 0, 0.45);
  }
  #play-hint small { display: block; margin-top: 0.5em; font-weight: 400; opacity: 0.8; }
</style>
<div id="play-hint">
  <span>Click to play<small>WASD to move &middot; Mouse to look &middot; Esc releases the cursor</small></span>
</div>
<script>
(function () {
  var hint = document.getElementById("play-hint");
  if (!hint) return;

  // The hint is shown whenever the cursor is free, and hidden while the game
  // owns the mouse. Clicking the canvas also hides it, so it still disappears
  // on browsers that refuse pointer lock.
  function sync() {
    if (document.pointerLockElement) hint.classList.add("hidden");
    else hint.classList.remove("hidden");
  }

  document.addEventListener("pointerlockchange", sync);
  var canvas = document.getElementById("canvas");
  if (canvas) {
    canvas.addEventListener("pointerdown", function () {
      hint.classList.add("hidden");
      // Ask for the pointer lock from inside the real click gesture. Godot
      // processes its input on the next animation frame, which some browsers
      // no longer treat as a user gesture, so the lock can silently fail.
      if (!document.pointerLockElement && canvas.requestPointerLock) {
        try { canvas.requestPointerLock(); } catch (e) { /* ignore */ }
      }
    });
  }
  sync();
})();
</script>
"""


def main():
    export_dir = os.path.abspath(sys.argv[1])
    out_dir = os.path.abspath(sys.argv[2])

    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    shutil.copytree(export_dir, out_dir)

    index_path = os.path.join(out_dir, "index.html")
    with open(index_path, "r", encoding="utf-8") as handle:
        html = handle.read()

    changed = False

    if "coi-serviceworker.js" not in html:
        if "</head>" in html:
            html = html.replace("</head>", HEAD_INJECT + "</head>", 1)
        else:
            html = HEAD_INJECT + html
        changed = True
        print("  injected coi-serviceworker.js into index.html")

    if "play-hint" not in html:
        if "</body>" in html:
            html = html.replace("</body>", HINT_HTML + "</body>", 1)
        else:
            html += HINT_HTML
        changed = True
        print("  injected click-to-play hint")

    if changed:
        with open(index_path, "w", encoding="utf-8") as handle:
            handle.write(html)

    shutil.copyfile(SW_SRC, os.path.join(out_dir, "coi-serviceworker.js"))
    print("  copied coi-serviceworker.js")

    # Stop GitHub Pages from running Jekyll over the build.
    open(os.path.join(out_dir, ".nojekyll"), "w").close()

    total = 0
    for name in sorted(os.listdir(out_dir)):
        path = os.path.join(out_dir, name)
        if os.path.isfile(path):
            size = os.path.getsize(path)
            total += size
            print(f"  {name:28s} {size / 1e6:8.2f} MB")
    print(f"  TOTAL                        {total / 1e6:8.2f} MB")

    if total > 95 * 1e6:
        print("WARNING: total is close to GitHub's 100 MB / repo limits.")


if __name__ == "__main__":
    main()
