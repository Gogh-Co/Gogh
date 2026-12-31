#!/usr/bin/env bats
#
# Checks that a theme ends up in the section of an existing foot.ini that the
# installed foot reads. `foot` is a stand-in that only answers `--version`.

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  export HOME="${BATS_TEST_TMPDIR}/home"
  CONFIG="${HOME}/.config/foot/foot.ini"
  mkdir -p "$(dirname "$CONFIG")" "${BATS_TEST_TMPDIR}/bin"
  export PATH="${BATS_TEST_TMPDIR}/bin:${PATH}"
}

# apply_dracula <foot version>
apply_dracula() {
  printf '#!/bin/sh\necho "foot version: %s +pgo +ime"\n' "$1" > "${BATS_TEST_TMPDIR}/bin/foot"
  chmod +x "${BATS_TEST_TMPDIR}/bin/foot"
  run env TERMINAL=foot GOGH_NONINTERACTIVE=1 bash "${REPO_ROOT}/installs/dracula.sh"
  [ "$status" -eq 0 ] || { echo "$output"; return 1; }
}

# Print the background, first and last color of a section of foot.ini
colors_of() {
  awk -v header="[$1]" '
    /^\[/ { inside = ($0 == header) }
    inside && /^(background|regular0|bright7)=/ { printf "%s ", $0 }
  ' "$CONFIG"
}

DRACULA="background=282A36 regular0=21222C bright7=FFFFFF "

@test "foot: a foot.ini without colors gets the theme and keeps the rest" {
  printf 'font=monospace:size=11\n\n[colors-dark]\nalpha=0.9\n# background=242424\n\n[mouse]\nhide-when-typing=yes\n' > "$CONFIG"
  apply_dracula 1.29.0

  [ "$(colors_of colors-dark)" = "$DRACULA" ]
  [ "$(grep -vE '^(background|foreground|(regular|bright)[0-7])=' "$CONFIG")" = \
    "$(cat "$(dirname "$CONFIG")"/foot.ini.*)" ]
}

@test "foot: the colors go into the section that the installed version reads" {
  apply_dracula 1.29.0
  [ "$(colors_of colors-dark)" = "$DRACULA" ]

  rm "$CONFIG"
  apply_dracula 1.25.0
  [ "$(colors_of colors)" = "$DRACULA" ]
}

@test "foot: sections with the old names are renamed for foot 1.26 and newer" {
  printf 'initial-color-theme=2\n[colors]\nbackground=000000\n[colors2]\nbackground = ffffff\n' > "$CONFIG"
  apply_dracula 1.28.0

  grep -qx 'initial-color-theme=light' "$CONFIG"
  [ "$(colors_of colors-dark)" = "background=000000 " ]
  [ "$(colors_of colors-light)" = "regular0=21222C bright7=FFFFFF background=282A36 " ]
  ! grep -qE '^\[colors2?\]' "$CONFIG"
}
