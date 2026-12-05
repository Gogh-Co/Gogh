# Render a preview of every theme a pull request adds, changes, renames or
# removes, for the "🎨 - Preview themes on PR" workflow
# (.github/workflows/preview-on-pr.yml):
#   - one PNG per theme version: a sample terminal session painted with the
#     theme, the same one the gogh-pr-preview web app draws
#   - comment.md: the PR comment that embeds those images, with each
#     theme's palette and, for changed themes, a before/after pair
#   - summary.json: how many themes were found and rendered
#
# The theme files are read with `git cat-file` at the two commits and parsed
# with yaml.safe_load: the PR's files are only ever data here, never code,
# which is what lets the workflow run this from the base branch with a write
# token (pull_request_target) on PRs from forks.
#
# Everything taken from a theme file (names, colors) is untrusted: names are
# escaped before they go into Markdown, colors are only used if they are
# valid #RRGGBB, files over MAX_FILE_BYTES are skipped and at most
# MAX_THEMES themes get images.
#
# Usage:
#   python tools/preview/render_pr_preview.py BASE HEAD --out DIR \
#       --image-url-base URL [--pr-url URL] [--app-url URL]
#
#   BASE, HEAD      commits to compare (the diff starts at their merge base,
#                   as GitHub's "Files changed" tab does)
#   --image-url-base  URL the images in DIR/images/ will be served from
#   --app-url       optional link to the interactive gogh-pr-preview app

import argparse
import html
import json
import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import quote

import yaml
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from lib.theme_common import COLOR_FIELDS, contrast_ratio, installer_slug

MARKER = "<!-- gogh-theme-preview -->"
MAX_THEMES = 40
MAX_FILE_BYTES = 64 * 1024
MAX_COMMENT_CHARS = 60000  # GitHub's limit is 65536

THEME_PATH = re.compile(r"^themes/[^/]+\.ya?ml$", re.IGNORECASE)
HEX = re.compile(r"^#[0-9A-Fa-f]{6}$")

COMPARED_FIELDS = ["name", "author", "variant", *COLOR_FIELDS, "background", "foreground", "cursor"]

COLOR_ROWS = [
    ("Black", "color_01", "color_09"),
    ("Red", "color_02", "color_10"),
    ("Green", "color_03", "color_11"),
    ("Yellow", "color_04", "color_12"),
    ("Blue", "color_05", "color_13"),
    ("Magenta", "color_06", "color_14"),
    ("Cyan", "color_07", "color_15"),
    ("White", "color_08", "color_16"),
]

STATUS_LABELS = {
    "added": "🆕 New",
    "modified": "✏️ Changed",
    "renamed": "🔀 Renamed",
    "removed": "🗑️ Removed",
}


# ---------------------------------------------------------------- git

def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True).stdout


def changed_theme_files(base, head):
    """[(status, path, previous_path)] for theme files changed between the
    merge base of BASE and HEAD, and HEAD. NUL-separated output, so names
    with spaces or quotes come through as they are."""
    merge_base = git("merge-base", base, head).decode().strip()
    raw = git("diff", "--name-status", "-z", "-M", "--diff-filter=ADMR", merge_base, head, "--", "themes/")
    parts = raw.decode("utf-8", errors="replace").split("\0")
    entries = []
    i = 0
    while i < len(parts) and parts[i]:
        code = parts[i][0]
        if code == "R":
            old, new = parts[i + 1], parts[i + 2]
            i += 3
            old_is_theme, new_is_theme = bool(THEME_PATH.match(old)), bool(THEME_PATH.match(new))
            if old_is_theme and new_is_theme:
                entries.append(("renamed", new, old))
            elif new_is_theme:
                entries.append(("added", new, None))
            elif old_is_theme:
                entries.append(("removed", old, None))
            continue
        path = parts[i + 1]
        i += 2
        if THEME_PATH.match(path):
            entries.append(({"A": "added", "M": "modified", "D": "removed"}[code], path, None))
    return merge_base, entries


def read_theme(rev, path):
    """(data, error) for the theme file at rev:path."""
    spec = f"{rev}:{path}"
    try:
        size = int(git("cat-file", "-s", spec).strip())
    except subprocess.CalledProcessError:
        return None, "file not found"
    if size > MAX_FILE_BYTES:
        return None, f"file is {size} bytes, over the {MAX_FILE_BYTES}-byte preview limit"
    try:
        data = yaml.safe_load(git("cat-file", "blob", spec).decode("utf-8"))
    except (yaml.YAMLError, UnicodeDecodeError) as exc:
        first_line = str(exc).strip().splitlines()[0] if str(exc).strip() else "invalid YAML"
        return None, f"invalid YAML: {first_line}"
    if not isinstance(data, dict):
        return None, "not a YAML mapping"
    return data, None


# ---------------------------------------------------------------- theme data

def hex_or_none(value):
    value = str(value).strip() if value is not None else ""
    return value.upper() if HEX.match(value) else None


def theme_colors(data):
    fields = [*COLOR_FIELDS, "background", "foreground", "cursor"]
    return {field: hex_or_none(data.get(field)) for field in fields}


def theme_name(data, path):
    name = data.get("name") if data else None
    name = str(name).strip() if name is not None else ""
    return name or Path(path).stem


def changed_fields(old, new):
    def norm(field, value):
        value = "" if value is None else str(value).strip()
        return value.upper() if HEX.match(value) else value
    return [f for f in COMPARED_FIELDS if norm(f, old.get(f)) != norm(f, new.get(f))]


# ---------------------------------------------------------------- image

FONT_DIRS = [
    "/usr/share/fonts/truetype/dejavu",
    "/usr/share/fonts/dejavu",
    "/usr/share/fonts/TTF",
]


def load_font(filename, size):
    for directory in FONT_DIRS:
        path = Path(directory) / filename
        if path.exists():
            return ImageFont.truetype(str(path), size)
    try:
        found = subprocess.run(
            ["fc-match", "-f", "%{file}", filename.rsplit(".", 1)[0].replace("-", ":style=")],
            check=True, capture_output=True, text=True,
        ).stdout.strip()
        if found:
            return ImageFont.truetype(found, size)
    except (OSError, subprocess.CalledProcessError):
        pass
    return ImageFont.load_default(size)


SCALE = 2
FONT_SIZE = 13 * SCALE
LINE_HEIGHT = round(FONT_SIZE * 1.5)
PAD_X = 16 * SCALE
PAD_TOP = 12 * SCALE
PAD_BOTTOM = 14 * SCALE
BAR_HEIGHT = 26 * SCALE
INK = "#18181B"        # Neon Ticket --ds-text (window frame)
PAPER = "#FFFFFF"      # Neon Ticket --ds-surface
MAGENTA = "#FF2BD6"    # Neon Ticket --nt-magenta

FONTS = {}


def fonts():
    if not FONTS:
        FONTS["regular"] = load_font("DejaVuSansMono.ttf", FONT_SIZE)
        FONTS["bold"] = load_font("DejaVuSansMono-Bold.ttf", FONT_SIZE)
        FONTS["italic"] = load_font("DejaVuSansMono-Oblique.ttf", FONT_SIZE)
        FONTS["title"] = load_font("DejaVuSans-Bold.ttf", 10 * SCALE)
    return FONTS


def c(n):
    return f"color_{n:02d}"


def seg(text, color="foreground", style="regular"):
    return (text, color, style)


def prompt(*cmd):
    return [
        seg("gogh", c(3), "bold"), seg("@"), seg("term", c(3), "bold"), seg(" "),
        seg("~/projects/gogh", c(5), "bold"), seg(" ("), seg("master", c(4)), seg(") "),
        seg("$ ", c(7), "bold"), *cmd,
    ]


def session_lines(name):
    """The sample session from gogh-pr-preview's TerminalPreview.vue. Colors
    follow the roles in Gogh's theme template: green = command, yellow =
    command second, blue = path, cyan = prompt, red = syntax string,
    magenta = syntax var, bright red = error, bright green = exec, bright
    blue = folder."""
    return [
        prompt(seg("ls", c(3)), seg(" "), seg("-F", c(4))),
        [seg("docs/", c(13), "bold"), seg("  "), seg("themes/", c(13), "bold"), seg("  "),
         seg("gogh.sh*", c(11), "bold"), seg("  "), seg("install.sh*", c(11), "bold"), seg("  "),
         seg("README.md")],
        prompt(seg("git", c(3)), seg(" status "), seg("-s", c(4))),
        [seg(" M", c(2)), seg(" README.md")],
        [seg("A ", c(3)), seg(f" themes/{name}.yml")],
        [seg("??", c(2)), seg(" notes.txt")],
        prompt(seg("cat", c(3)), seg(" greet.py")),
        [seg("# Say hello in every color", c(9), "italic")],
        [seg("def", c(4)), seg(" "), seg("greet", c(5)), seg("("), seg("name", c(6)), seg(": "),
         seg("str", c(7)), seg(") -> "), seg("str", c(7)), seg(":")],
        [seg("    "), seg("return", c(4)), seg(" "), seg('f"Hello, ', c(2)), seg("{name}", c(6)),
         seg('!"', c(2))],
        [seg("print", c(5)), seg("("), seg("greet", c(5)), seg("("), seg('"Gogh"', c(2)), seg("), "),
         seg("256", c(14)), seg(")")],
        prompt(seg("python", c(3)), seg(" greet.py "), seg("--loud", c(4))),
        [seg("Traceback (most recent call last):", c(10))],
        [seg("error: ", c(10), "bold"), seg("unrecognized flag "), seg("'--loud'", c(12))],
        prompt(seg("gogh-colors", c(3))),
    ]


def render_terminal(colors, name):
    f = fonts()
    char_w = f["regular"].getlength("M")
    bg = colors["background"] or "#000000"
    fg = colors["foreground"] or "#FFFFFF"
    pick = lambda field: colors.get(field) or fg  # noqa: E731

    lines = session_lines(name)
    swatch_rows = [COLOR_FIELDS[:8], COLOR_FIELDS[8:]]
    cols = max(
        max(sum(len(s[0]) for s in line) for line in lines),
        8 * 3 + 1 + 8 * 3,
    )
    rows = len(lines) + len(swatch_rows) + 1  # + final prompt with cursor

    width = round(PAD_X * 2 + cols * char_w)
    height = BAR_HEIGHT + PAD_TOP + rows * LINE_HEIGHT + PAD_BOTTOM
    img = Image.new("RGB", (width, height), bg)
    draw = ImageDraw.Draw(img)

    # Window bar: the design system's ink, like the web app.
    draw.rectangle([0, 0, width, BAR_HEIGHT], fill=INK)
    dot = 9 * SCALE
    dot_y = (BAR_HEIGHT - dot) // 2
    for i in range(3):
        x = 10 * SCALE + i * (dot + 6 * SCALE)
        draw.rectangle([x, dot_y, x + dot - 1, dot_y + dot - 1], fill=MAGENTA if i == 0 else PAPER)
    title = name.upper()
    spacing = 1.6 * SCALE
    max_title_w = width - 2 * (10 * SCALE + 3 * dot + 12 * SCALE + 6 * SCALE)

    def title_width(text):
        return sum(f["title"].getlength(ch) + spacing for ch in text) - spacing

    while title and title_width(title) > max_title_w:
        title = title[:-2] + "…" if len(title) > 1 else ""
    x = (width - title_width(title)) / 2
    ty = (BAR_HEIGHT - 10 * SCALE) / 2 - SCALE
    for ch in title:
        draw.text((x, ty), ch, font=f["title"], fill=PAPER)
        x += f["title"].getlength(ch) + spacing

    # Session text. Monospace: every segment starts at its column.
    ascent_pad = (LINE_HEIGHT - FONT_SIZE) / 2

    def y_of(row):
        return BAR_HEIGHT + PAD_TOP + row * LINE_HEIGHT

    def x_of(col):
        return PAD_X + col * char_w

    for row, line in enumerate(lines):
        col = 0
        for text, color, style in line:
            draw.text((x_of(col), y_of(row) + ascent_pad), text, font=f[style], fill=pick(color))
            col += len(text)

    # Palette: a 3-cell block of each color, then "Aa" written in it.
    for r, fields in enumerate(swatch_rows):
        row = len(lines) + r
        for i, field in enumerate(fields):
            x0 = x_of(i * 3)
            draw.rectangle([x0, y_of(row), x_of(i * 3 + 3) - 1, y_of(row + 1) - 1], fill=colors[field] or bg)
            draw.text((x_of(25 + i * 3), y_of(row) + ascent_pad), "Aa", font=f["regular"], fill=pick(field))

    row = len(lines) + len(swatch_rows)
    draw.text((x_of(0), y_of(row) + ascent_pad), "gogh", font=f["bold"], fill=pick(c(3)))
    draw.text((x_of(4), y_of(row) + ascent_pad), " $ ", font=f["bold"], fill=pick(c(7)))
    cursor = colors["cursor"] or fg
    draw.rectangle([x_of(7), y_of(row), x_of(8) - 1, y_of(row + 1) - 1], fill=cursor)
    return img


# ---------------------------------------------------------------- markdown

MD_BACKSLASH = set("\\`*_{}[]()+-.!|~:")
MD_ENTITIES = {"&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;", "@": "&#64;", "#": "&#35;"}


def md(text, limit=120):
    """Untrusted text as inert Markdown: Markdown punctuation backslash-
    escaped, HTML special characters as entities, and @ / # as entities so a
    theme name can't mention people, link issues or start a heading."""
    text = " ".join(str(text).split())
    if len(text) > limit:
        text = text[: limit - 1] + "…"
    return "".join("\\" + ch if ch in MD_BACKSLASH else MD_ENTITIES.get(ch, ch) for ch in text)


def code(text, limit=200):
    """Untrusted text in a code span: Markdown, mentions and issue links are
    inert there, so only backticks (which would close it) are dropped."""
    text = " ".join(str(text).split()).replace("`", "'")
    if len(text) > limit:
        text = text[: limit - 1] + "…"
    return f"`{text}`"


def attr(text, limit=120):
    text = " ".join(str(text).split())[:limit]
    return html.escape(text, quote=True).replace("@", "&#64;")


def swatch(value):
    # GitHub draws a color chip next to a hex code in backticks.
    return f"`{value}`" if value else "—"


def palette_table(colors):
    out = ["| | Normal | Bright |", "| --- | --- | --- |"]
    for label, normal, bright in COLOR_ROWS:
        out.append(f"| {label} | {swatch(colors[normal])} | {swatch(colors[bright])} |")
    out.append(f"| Background | {swatch(colors['background'])} | |")
    out.append(f"| Foreground | {swatch(colors['foreground'])} | |")
    out.append(f"| Cursor | {swatch(colors['cursor'])} | |")
    return "\n".join(out)


def contrast_note(colors):
    if colors["background"] and colors["foreground"]:
        ratio = contrast_ratio(colors["foreground"], colors["background"])
        return f"contrast {ratio:.1f}:1"
    return None


def img_tag(image, alt, max_width=None):
    # Rendered at 2x; shown at half size so it stays sharp on HiDPI screens.
    width = image["w"] // 2
    if max_width:
        width = min(width, max_width)
    return f'<img src="{image["url"]}" alt="{attr(alt)}" width="{width}">'


def build_comment(entries, args, short_head, rendered_count, include_palettes=True):
    counts = {}
    for e in entries:
        counts[e["status"]] = counts.get(e["status"], 0) + 1
    words = {"added": "new", "modified": "changed", "renamed": "renamed", "removed": "removed"}
    summary = ", ".join(f"**{counts[s]}** {words[s]}" for s in words if s in counts)

    out = [MARKER, "## 🎨 Theme preview", ""]
    if args.note.strip():
        # From a maintainer (workflow_dispatch input), not from the PR.
        out += [f"> [!NOTE]\n> {' '.join(args.note.split())}", ""]
    if not entries:
        out.append("This PR no longer adds or changes any theme in `themes/`.")
    else:
        noun = "theme" if len(entries) == 1 else "themes"
        out.append(f"{len(entries)} {noun} in this PR: {summary}. Rendered from commit `{short_head}`.")
    if len(entries) > rendered_count:
        out.append("")
        out.append(f"> Only the first {rendered_count} themes have images; the rest are listed by name.")
    out.append("")

    for e in entries:
        status = e["status"]
        name = e["name"]
        heading = f"### {STATUS_LABELS[status]} · {md(name)}"
        if status == "renamed" and e.get("old_name") and e["old_name"] != name:
            heading = f"### {STATUS_LABELS[status]} · {md(e['old_name'])} → {md(name)}"
        out.append(heading)
        out.append("")

        meta = []
        data = e.get("head_data") or e.get("base_data") or {}
        variant = str(data.get("variant") or "").strip()
        if variant:
            meta.append(f"variant {code(variant, 20)}")
        colors = e.get("head_colors") or e.get("base_colors")
        note = contrast_note(colors) if colors else None
        if note:
            meta.append(note)
        if status in ("modified", "renamed") and e.get("changes") is not None:
            if e["changes"]:
                meta.append("changed: " + ", ".join(f"`{f}`" for f in e["changes"]))
            elif status == "modified":
                meta.append("no change to name, author, variant or colors")
        meta.append(f"[{code(e['path'])}]({e['file_url']})" if e.get("file_url") else code(e["path"]))
        out.append(" · ".join(meta))
        out.append("")

        if e.get("error"):
            out.append(f"> ⚠️ Couldn't preview this theme: {md(e['error'], 200)}")
            out.append("")
            continue

        head_img, base_img = e.get("head_image"), e.get("base_image")
        if head_img and base_img:
            out.append("<table><tr><th>Before</th><th>After</th></tr><tr>")
            out.append(f"<td>{img_tag(base_img, 'Before: ' + e['old_name'], 420)}</td>")
            out.append(f"<td>{img_tag(head_img, 'After: ' + name, 420)}</td>")
            out.append("</tr></table>")
        elif head_img or base_img:
            out.append(img_tag(head_img or base_img, f"{name} preview"))
        out.append("")

        if include_palettes and status != "removed" and e.get("head_colors"):
            out.append("<details><summary>Palette</summary>")
            out.append("")
            out.append(palette_table(e["head_colors"]))
            out.append("")
            out.append("</details>")
            out.append("")

    footer = ["Updated on every push to this PR"]
    if args.app_url:
        footer.append(f"[Open the interactive preview]({args.app_url})")
    out.append("---")
    out.append("<sub>" + " · ".join(footer) + "</sub>")
    return "\n".join(out) + "\n"


# ---------------------------------------------------------------- main

def main():
    parser = argparse.ArgumentParser(description="Render theme previews and the PR comment for a commit range.")
    parser.add_argument("base")
    parser.add_argument("head")
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--image-url-base", required=True)
    parser.add_argument("--file-url-base", default="", help="e.g. https://github.com/OWNER/REPO/blob/HEADSHA")
    parser.add_argument("--app-url", default="")
    parser.add_argument("--note", default="", help="shown at the top of the comment (maintainer input)")
    args = parser.parse_args()

    head = git("rev-parse", "--verify", f"{args.head}^{{commit}}").decode().strip()
    merge_base, changed = changed_theme_files(args.base, head)

    images_dir = args.out / "images"
    images_dir.mkdir(parents=True, exist_ok=True)
    url_base = args.image_url_base.rstrip("/")
    file_url_base = args.file_url_base.rstrip("/")

    entries = []
    rendered = 0
    used_names = set()

    def save(img, stem):
        filename = f"{stem}.png"
        n = 1
        while filename in used_names:
            filename = f"{stem}-{n}.png"
            n += 1
        used_names.add(filename)
        # A theme has 19 colors plus their anti-aliasing blends: a 256-color
        # palette PNG looks the same and is about a quarter of the size.
        img.quantize(256, dither=Image.Dither.NONE).save(images_dir / filename, optimize=True)
        return {"url": f"{url_base}/{filename}", "w": img.width}

    for index, (status, path, previous) in enumerate(changed):
        entry = {"status": status, "path": path}
        if status != "removed":
            entry["head_data"], head_error = read_theme(head, path)
            entry["head_colors"] = theme_colors(entry["head_data"]) if entry["head_data"] else None
            if file_url_base:
                entry["file_url"] = f"{file_url_base}/{'/'.join(quote(part, safe='') for part in path.split('/'))}"
        else:
            head_error = None
        if status != "added":
            entry["base_data"], base_error = read_theme(merge_base, previous or path)
            entry["base_colors"] = theme_colors(entry["base_data"]) if entry["base_data"] else None
        else:
            base_error = None

        entry["name"] = theme_name(entry.get("head_data") or entry.get("base_data"), path)
        entry["old_name"] = theme_name(entry.get("base_data"), previous or path) if status != "added" else None
        if entry.get("head_data") and entry.get("base_data"):
            entry["changes"] = changed_fields(entry["base_data"], entry["head_data"])
        entry["error"] = head_error if status != "removed" else base_error

        if not entry["error"] and rendered < MAX_THEMES:
            slug = (installer_slug(entry["name"]) or "theme")[:60]
            stem = f"{index + 1:02d}-{slug}"
            if entry.get("head_colors"):
                entry["head_image"] = save(render_terminal(entry["head_colors"], entry["name"]), stem)
            # A "before" image only when it looks different: a rename alone
            # shows just the new version.
            colors_changed = entry.get("base_colors") != entry.get("head_colors")
            if entry.get("base_colors") and (status == "removed" or colors_changed):
                entry["base_image"] = save(render_terminal(entry["base_colors"], entry["old_name"]), f"{stem}-before")
            rendered += 1
        entries.append(entry)

    short_head = head[:7]
    comment = build_comment(entries, args, short_head, min(len(entries), MAX_THEMES))
    if len(comment) > MAX_COMMENT_CHARS:
        comment = build_comment(entries, args, short_head, min(len(entries), MAX_THEMES), include_palettes=False)
    (args.out / "comment.md").write_text(comment, encoding="utf-8")
    (args.out / "summary.json").write_text(
        json.dumps({"themes": len(entries), "rendered": rendered, "head": head}) + "\n", encoding="utf-8"
    )
    print(f"{len(entries)} theme file(s) changed, {rendered} rendered -> {args.out}")


if __name__ == "__main__":
    main()
