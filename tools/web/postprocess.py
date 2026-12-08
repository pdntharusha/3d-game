"""Turns a Godot Web export into a folder that can be served by GitHub Pages.

Godot 4.2 needs COOP/COEP headers for its threads, which GitHub Pages cannot
send, so we register coi-serviceworker.js from the page itself.

Usage: python tools/web/postprocess.py <export_dir> <output_dir>
"""

import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SW_SRC = os.path.join(HERE, "coi-serviceworker.js")

INJECT = '  <script src="coi-serviceworker.js"></script>\n'


def main():
    export_dir = os.path.abspath(sys.argv[1])
    out_dir = os.path.abspath(sys.argv[2])

    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    shutil.copytree(export_dir, out_dir)

    index_path = os.path.join(out_dir, "index.html")
    with open(index_path, "r", encoding="utf-8") as handle:
        html = handle.read()

    if "coi-serviceworker.js" not in html:
        if "</head>" in html:
            html = html.replace("</head>", INJECT + "</head>", 1)
        else:
            html = INJECT + html
        with open(index_path, "w", encoding="utf-8") as handle:
            handle.write(html)
        print("  injected coi-serviceworker.js into index.html")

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
        print("WARNING: total is close to GitHub's 100 MB per-file / repo limits.")


if __name__ == "__main__":
    main()
