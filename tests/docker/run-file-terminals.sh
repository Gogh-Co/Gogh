#!/usr/bin/env bash
# Runs the real apply-colors.sh (via installs/dracula.sh, the same contract
# a real install uses) against terminals whose apply_* function just writes
# a plain config file -- no dconf/gsettings/D-Bus involved. Each one gets a
# fresh $HOME inside a disposable container.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/assert.sh
REPO_ROOT="$(cd ../.. && pwd)"

echo "=== file-based terminals ==="

docker build -q -f file-terminals/Dockerfile -t gogh-test-file file-terminals >/tmp/build_file.log 2>&1 \
  || { fail "docker build" "$(tail -c 500 /tmp/build_file.log)"; suite_summary "file-terminals" || exit 1; exit 0; }

# run_terminal <name> <terminal> <setup-shell-snippet> <resulting-config-file> <needle>
run_terminal() {
  local name="$1" terminal="$2" setup="$3" cfgfile="$4" needle="$5"

  local script="
set -e
export HOME=/root
$setup
export TERMINAL=$terminal
export GOGH_NONINTERACTIVE=1
export LOOP=1 OPTLENGTH=1
export SCRIPT_PATH=/repo
source /repo/installs/dracula.sh >/tmp/out 2>&1
echo APPLY_EXIT=\$?
cat /tmp/out
echo '--- config file ---'
cat '$cfgfile' 2>&1 || echo 'MISSING FILE'
"

  local out status
  out="$(docker run --rm -v "$REPO_ROOT:/repo:ro" gogh-test-file bash -c "$script" 2>&1)" && status=0 || status=$?

  if [ "$status" -ne 0 ] || ! echo "$out" | grep -q "APPLY_EXIT=0"; then
    fail "$name: apply-colors.sh exits 0" "$(echo "$out" | tail -c 500)"
    return
  fi
  pass "$name: apply-colors.sh exits 0"

  if echo "$out" | grep -qF -- "$needle"; then
    pass "$name: config file contains Dracula's $needle"
  else
    fail "$name: config file contains Dracula's $needle" "$(echo "$out" | tail -c 400)"
  fi
}

# Dracula's color_01 (#21222C) and background (#282A36) are used as needles
# below since they're each somewhat distinctive to this theme.

# With GOGH_NONINTERACTIVE and no GOGH_USE_NEW_THEME, apply_xfce4-terminal
# deliberately skips patching the live terminalrc (see #440) -- but it
# always writes the color scheme file itself, so check that instead.
run_terminal "xfce4-terminal" "xfce4-terminal" \
  "" \
  "/root/.local/share/xfce4/terminal/colorschemes/dracula.theme" \
  "282A36"

# Multi-select must not abort part-way through applying queued themes.
run_multi_terminal() {
  local name="$1" terminal="$2" list="$3" cfgfile="$4" needle="$5"

  local script="
set -e
export HOME=/root
export TERMINAL=$terminal
export GOGH_NONINTERACTIVE=1
export GOGH_USE_NEW_THEME=yes
export SCRIPT_PATH=/repo
printf '%s\n' '$list' | bash /repo/gogh.sh >/tmp/gogh_multi.out 2>&1
echo APPLY_EXIT=\$?
cat /tmp/gogh_multi.out
echo '--- config file ---'
ls -1 /root/.local/share/xfce4/terminal/colorschemes 2>/dev/null || true
cat '$cfgfile' 2>&1 || echo 'MISSING FILE'
"

  local out status
  out="$(docker run --rm -v "$REPO_ROOT:/repo:ro" gogh-test-file bash -c "$script" 2>&1)" && status=0 || status=$?

  if [ "$status" -ne 0 ]; then
    fail "$name: apply-colors.sh exits 0" "$(echo "$out" | tail -c 500)"
    return
  fi
  pass "$name: apply-colors.sh exits 0"

  if echo "$out" | grep -qF -- "$needle"; then
    pass "$name: config file contains Everforest's $needle"
  else
    fail "$name: config file contains Everforest's $needle" "$(echo "$out" | tail -c 400)"
  fi
}

# The checked theme goes last, after five others. Its number is looked up in the
# THEMES array because it changes whenever a theme is added before it.
multi_last="$(sed -n "s/^  '\(.*\)\.sh'\$/\1/p" "$REPO_ROOT/gogh.sh" | grep -nx 'everforest-light-soft' | cut -d: -f1)" \
  || { echo "everforest-light-soft is not in the THEMES array of gogh.sh" >&2; exit 1; }

run_multi_terminal "xfce4-terminal (multi)" "xfce4-terminal" "$(seq -s ' ' "$((multi_last - 5))" "$multi_last")" \
  "/root/.local/share/xfce4/terminal/colorschemes/everforest-light-soft.theme" \
  "5C6A72"

# apply_alacritty writes the theme to gogh.toml and imports it from
# alacritty.toml, creating that file when Alacritty was never configured.
run_terminal "alacritty" "alacritty" \
  "" \
  "/root/.config/alacritty/gogh.toml" \
  "21222C"

# A config with color tables (as Gogh's old Python helper left them) would
# override the import, so those get commented out and the import added.
run_terminal "alacritty (existing colors)" "alacritty" \
  "mkdir -p /root/.config/alacritty && printf '[colors.primary]\nbackground = \"#000000\"\n' > /root/.config/alacritty/alacritty.toml" \
  "/root/.config/alacritty/alacritty.toml" \
  '"~/.config/alacritty/gogh.toml"'

# apply_terminator creates the config when Terminator was never launched
# (the old Python helper crashed there with FileNotFoundError).
run_terminal "terminator" "terminator" \
  "" \
  "/root/.config/terminator/config" \
  "21222C"

# ...and writes into profiles.default in place in the minimal config a real
# Terminator creates on first launch.
run_terminal "terminator (existing config)" "terminator" \
  "mkdir -p /root/.config/terminator && printf '[profiles]\n[[default]]\n' > /root/.config/terminator/config" \
  "/root/.config/terminator/config" \
  "21222C"

# apply_ghostty always writes the theme file regardless of GOGH_NONINTERACTIVE
# (unlike xfce4-terminal, there's no separate "apply now" step to skip).
run_terminal "ghostty" "ghostty" \
  "" \
  "/root/.config/ghostty/themes/Gogh Dracula" \
  "#21222C"

# apply_contour only registers the color scheme, whether or not a contour.yml
# exists; the profile that uses it is the user's to edit.
run_terminal "contour" "contour" \
  "" \
  "/root/.config/contour/colorschemes/Gogh Dracula.yml" \
  "#21222C"

# apply_zellij only registers the theme, whether or not a config.kdl exists;
# the `theme` option is the user's to set.
run_terminal "zellij" "zellij" \
  "" \
  "/root/.config/zellij/themes/Gogh Dracula.kdl" \
  "#21222C"

run_terminal "xterm" "xterm" \
  "" \
  "/root/.config/gogh/xterm.ad" \
  "#21222C"

# For terminals whose user files must survive: check what's left of those after
# applying two themes, one of them twice.
# run_preserving <name> <terminal> <setup-shell-snippet> <check-shell-snippet> [<themes>]
run_preserving() {
  local name="$1" terminal="$2" setup="$3" check="$4" themes="${5-dracula nord dracula}"

  local script="
set -e
export HOME=/root TERMINAL=$terminal GOGH_NONINTERACTIVE=1 SCRIPT_PATH=/repo
$setup
for theme in $themes; do bash /repo/installs/\$theme.sh; done
$check
"

  local out
  if out="$(docker run --rm -v "$REPO_ROOT:/repo:ro" gogh-test-file bash -c "$script" 2>&1)"; then
    pass "$name"
  else
    fail "$name" "$(echo "$out" | tail -c 500)"
  fi
}

# The user's last line has no newline: the include must not be glued to it
run_preserving "xterm (existing resources): kept, theme included once" "xterm" \
  "printf 'XTerm*faceSize: 12' > ~/XTerm" \
  "grep -qx 'XTerm\*faceSize: 12' ~/XTerm
[ \"\$(grep -cx '#include \"/root/.config/gogh/xterm.ad\"' ~/XTerm)\" = 1 ]
[ \"\$(grep -cx '#include \"/root/.config/gogh/xterm.ad\"' ~/UXTerm)\" = 1 ]"

cosmic_dir=/root/.config/cosmic/com.system76.CosmicTerm/v1

run_terminal "cosmic-term" "cosmic-term" \
  "" \
  "$cosmic_dir/color_schemes_dark" \
  "#21222C"

# The layout COSMIC Terminal writes. The user's own Dracula must stay apart
# from Gogh's, and the other scheme has a name that needs escaping.
cosmic_setup="mkdir -p $cosmic_dir && cd $cosmic_dir
cat > color_schemes_dark <<'EOF'
{
    0: (
        name: \"Dracula\",
        background: \"#010203\",
        normal: (
            black: \"#040506\",
        ),
    ),
    7: (
        name: \"it\\'s \\\"mine\\\"\",
        foreground: \"#0A0B0C\",
    ),
}
EOF
cp color_schemes_dark /tmp/before"

# Dracula is applied again after Nord, so it has to keep id 8
run_preserving "cosmic-term (existing schemes): kept, no duplicates, Dracula selected" "cosmic-term" \
  "$cosmic_setup" \
  "head -n 12 color_schemes_dark | cmp - <(head -n 12 /tmp/before)
diff <(grep -E '^    [0-9]+:|^        name:' color_schemes_dark | tail -n 4 | tr -d ' ') - <<'EOF'
8:(
name:\"GoghDracula\",
9:(
name:\"GoghNord\",
EOF
grep -qx '\"Gogh Dracula\"' syntax_theme_dark
grep -qx '\"Gogh Dracula\"' syntax_theme_light
cmp /tmp/before \"\$(find . -name 'color_schemes_dark.*' | sort | head -n 1)\"
[ -z \"\$(find . -name '.atomicwrite*')\" ]"

# A file Gogh can't be sure to understand must be refused, not rewritten
for broken in "a comment:2i\    // a comment" "an unclosed section:/^        ),/d"; do
  run_preserving "cosmic-term (${broken%%:*}): refused and left alone" "cosmic-term" \
    "$cosmic_setup
sed -i '${broken#*:}' color_schemes_dark
cp color_schemes_dark /tmp/before" \
    "bash /repo/installs/dracula.sh && exit 1
cmp color_schemes_dark /tmp/before
[ \"\$(ls -A)\" = color_schemes_dark ]" \
    ""
done

# The terminals below are detected from the environment, so TERMINAL is left
# empty and the theme goes through gogh.sh, which has its own copy of the
# detection. `script` provides the terminal that gets recolored; what Gogh
# sends to it ends up in /tmp/tty.
apply_on_tty="script -qec 'bash /repo/gogh.sh dracula' /tmp/tty >/dev/null"
recolored="grep -qF ']11;#282A36' /tmp/tty"

# GOGH_NONINTERACTIVE discards stdout, which the colors used to be sent to
run_preserving "wezterm: detected and recolored" "" \
  "export TERM=xterm-256color TERM_PROGRAM=WezTerm; $apply_on_tty" \
  "$recolored" \
  ""

for terminal in wezterm vscode; do
  run_preserving "$terminal (no terminal): fails instead of reporting success" "$terminal" \
    "" \
    "setsid -w bash /repo/installs/dracula.sh && exit 1; true" \
    ""
done

run_preserving "vscode: detected, recolored and settings printed as JSON" "" \
  "unset GOGH_NONINTERACTIVE; export TERM=xterm-256color TERM_PROGRAM=vscode; $apply_on_tty" \
  "$recolored
{ echo '{'; tr -d '\r' < /tmp/tty | sed -n '/^\"workbench.colorCustomizations/,/^},/p' | sed '\$s/,//' | sed 'N;\$!P;\$!D;s/,\n}/\n}/'; echo '}'; } > /tmp/settings.json
python3 -c 'import json; c = json.load(open(\"/tmp/settings.json\"))[\"workbench.colorCustomizations\"]
assert len(c) == 19 and c[\"terminal.ansiBlack\"] == \"#21222C\" and c[\"terminal.ansiBrightWhite\"] == \"#FFFFFF\", c'" \
  ""

# Terminals opened from a shell of another one inherit its environment. The
# copy of bash gives the parent process the name of the real terminal.
for from in TERM_PROGRAM=vscode TERM_PROGRAM=WezTerm TERM_PROGRAM=BlackBox WT_SESSION=x; do
  for script in gogh.sh installs/dracula.sh; do
    [ "$script" = gogh.sh ] && args=dracula || args=
    run_preserving "alacritty opened with $from ($script): still detected as alacritty" "" \
      "cp /bin/bash /tmp/alacritty; export TERM=xterm-256color $from; /tmp/alacritty -c 'bash /repo/$script $args; exit'" \
      "grep -q 282A36 ~/.config/alacritty/gogh.toml" \
      ""
  done
done

# Stands in for gsettings (GS) and for the Flatpak's: logs how it was called
fake_settings="mkdir -p /tmp/bin && printf '#!/bin/sh\necho \"\$0 \$*\" >> /tmp/calls\n' | tee /tmp/bin/gsettings > /tmp/bin/flatpak
chmod +x /tmp/bin/* && export PATH=/tmp/bin:\$PATH TERM=xterm-256color"
check_scheme="python3 -c 'import json, sys; s = json.load(open(sys.argv[1]))
assert s[\"name\"] == \"Gogh Dracula\" and len(s[\"palette\"]) == 16 and s[\"background-color\"] == \"#282A36\", s'"

run_preserving "blackbox: scheme written and selected" "" \
  "$fake_settings; export TERMINAL=blackbox-termin; $apply_on_tty" \
  "$check_scheme '/root/.local/share/blackbox/schemes/Gogh Dracula.json'
grep -qx \"/tmp/bin/gsettings set com.raggesilver.BlackBox theme-dark 'Gogh Dracula'\" /tmp/calls
grep -qx \"/tmp/bin/gsettings set com.raggesilver.BlackBox theme-light 'Gogh Dracula'\" /tmp/calls
$recolored" \
  ""

flatpak_schemes=/root/.var/app/com.raggesilver.BlackBox/data/blackbox/schemes
run_preserving "blackbox (Flatpak): detected, scheme written and selected in the sandbox" "" \
  "$fake_settings; export TERM_PROGRAM=BlackBox BLACKBOX_THEMES_DIR=$flatpak_schemes; $apply_on_tty" \
  "$check_scheme '$flatpak_schemes/Gogh Dracula.json'
grep -qx \"/tmp/bin/flatpak run --command=gsettings com.raggesilver.BlackBox set com.raggesilver.BlackBox theme-dark 'Gogh Dracula'\" /tmp/calls" \
  ""

# Windows itself can't run here: these stand in for the programs that say where
# %LOCALAPPDATA% is, with a user name that needs the right encoding.
appdata="/mnt/c/Users/José/AppData/Local"
fragments="$appdata/Microsoft/Windows Terminal/Fragments/Gogh"
windows_env="mkdir -p /tmp/bin '$appdata'; export PATH=/tmp/bin:\$PATH TERM=xterm-256color WT_SESSION=x"
fake_wsl="printf '#!/bin/sh\nprintf \"C:\\\\\\\\Users\\\\\\\\José\\\\\\\\AppData\\\\\\\\Local\\\\r\\\\n\" | iconv -f UTF-8 -t UTF-16LE\n' > /tmp/bin/cmd.exe
printf '#!/bin/sh\n[ \"\$2\" = \"C:\\\\\\\\Users\\\\\\\\José\\\\\\\\AppData\\\\\\\\Local\" ] && echo \"$appdata\"\n' > /tmp/bin/wslpath
chmod +x /tmp/bin/*"
fake_cygpath="printf '#!/bin/sh\necho \"$appdata\"\n' > /tmp/bin/cygpath; chmod +x /tmp/bin/*"
guid=2c4de342-38b7-51cf-b940-2309a097f518
check_fragments="python3 -c 'import json, sys; d = sys.argv[1] + \"/\"
s, = json.load(open(d + \"Gogh Dracula.json\"))[\"schemes\"]
assert s[\"name\"] == \"Gogh Dracula\" and len(s) == 20 and s[\"purple\"] == \"#FF79C6\" and s[\"brightWhite\"] == \"#FFFFFF\", s
p, = json.load(open(d + \"profile-$guid.json\"))[\"profiles\"]
assert p == {\"updates\": \"{$guid}\", \"colorScheme\": \"Gogh Dracula\"}, p' '$fragments'"

run_preserving "windows-terminal (WSL): detected, fragments written" "" \
  "$windows_env WT_PROFILE_ID='{$guid}'; $fake_wsl; $apply_on_tty" \
  "$check_fragments; $recolored" \
  ""

run_preserving "windows-terminal (Git Bash, Cygwin): detected, fragments written" "" \
  "$windows_env WT_PROFILE_ID='{$guid}'; $fake_cygpath; $apply_on_tty" \
  "$check_fragments" \
  ""

run_preserving "windows-terminal (WSL without Windows programs): fails" "windows-terminal" \
  "" \
  "bash /repo/installs/dracula.sh && exit 1; true" \
  ""

run_terminal "foot" "foot" \
  "" \
  "/root/.config/foot/foot.ini" \
  "21222C"

# The usual foot.ini: a copy of the packaged one, with every color commented out
run_preserving "foot (packaged foot.ini): theme applied, accepted by foot" "foot" \
  "mkdir -p ~/.config/foot && cp /etc/xdg/foot/foot.ini ~/.config/foot/" \
  "foot --check-config
[ \"\$(grep -cx 'background=282A36' ~/.config/foot/foot.ini)\" = 1 ]
[ \"\$(grep -c '^bright7=' ~/.config/foot/foot.ini)\" = 1 ]"

# .profile only has metadata (name, parent, which colorscheme to use) --
# the actual colors live in the separate .colorscheme file, as decimal RGB
# (no spaces): #21222C = 33,34,44.
run_terminal "konsole" "konsole" \
  "mkdir -p /root/.config && echo 'DefaultProfile=Dracula.profile' > /root/.config/konsolerc" \
  "/root/.local/share/konsole/Dracula.colorscheme" \
  "33,34,44"

run_terminal "kitty" "kitty" \
  "mkdir -p /root/.config/kitty && touch /root/.config/kitty/kitty.conf" \
  "/root/.config/kitty/colors.conf" \
  "21222C"

# kmscon stores colors as decimal RGB triples, not hex: #21222C = 33,34,44.
run_terminal "kmscon" "kmscon" \
  "mkdir -p /etc/kmscon && touch /etc/kmscon/kmscon.conf" \
  "/etc/kmscon/kmscon.conf" \
  "33, 34, 44"

run_terminal "termux" "termux" \
  "mkdir -p /root/.termux" \
  "/root/.termux/colors.properties" \
  "#21222c"

# apply_linux_vt picks the system-wide dir only when $USER = "root", but
# $USER is unset in a plain container (no login shell set it) even though
# we are root (id -u = 0) -- a real portability gap worth knowing about,
# separate from what this test checks. So it falls back to ~/.vtrgb-gogh
# here, same as any non-root user would get.
run_terminal "linux (vt)" "linux" \
  "" \
  "/root/.vtrgb-gogh/Dracula" \
  "#21222C"

# mintty: regression-test the #385/#553 append fix specifically, by seeding
# a .minttyrc that's missing the Black= key entirely instead of leaving it
# to be created fresh -- that's the exact case the old replace-only sed
# used to silently drop.
run_terminal "mintty (missing key)" "mintty" \
  "mkdir -p /root && printf 'BoldBlack=100,100,100\n' > /root/.minttyrc" \
  "/root/.minttyrc" \
  "Black="

suite_summary "file-terminals"
