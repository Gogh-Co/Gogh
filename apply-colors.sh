#!/usr/bin/env bash


# | ===========================================
# | SETUP
# | ===========================================

# |
# | Early prerequisites check
# | ===========================================
UUIDGEN="${UUIDGEN:-$(command -v uuidgen | xargs echo)}"
DCONF="${DCONF:-$(command -v dconf | xargs echo)}"
GCONF="${GCONF:-$(command -v gconftool-2 | xargs echo)}"
GS="${GS:-$(command -v gsettings | xargs echo)}"
# Note: `xargs echo` makes the command succeed even when the program does
# not exist, otherwise the script would exit (elementary OS).

# |
# | Make sure all exported variables get unset no matter what
# | ===========================================
# This is defined here because this script gets called even when `gogh.sh`
# was not. Exported variables in `gogh.sh` are handled there, in case there
# was an error before this script was called.
GLOBAL_VAR_CLEANUP() {
  unset PROFILE_NAME
  unset PROFILE_SLUG
  unset scratchdir
  unset TILIX_RES
  unset TERMINAL
  unset LOOP
  unset OPTLENGTH

  for c in $(seq -s " " -w 16); do
    unset "DEMO_COLOR_${c}"
    unset "COLOR_${c}"
  done

  unset BACKGROUND_COLOR
  unset FOREGROUND_COLOR
  unset CURSOR_COLOR
  unset HIGHLIGHT_FG_COLOR
  unset HIGHLIGHT_BG_COLOR
  unset USE_SYS_TRANSPARENCY
  unset PROFILE_NAME
}

SCRIPT_PATH="${SCRIPT_PATH:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"

# Note: Since all scripts are invoked in a subshell, the traps from the parent
# shell are not inherited. Hence traps defined in `gogh.sh` and
# `print-themes.sh` will still trigger.
trap 'GLOBAL_VAR_CLEANUP; trap - EXIT' EXIT HUP INT QUIT PIPE TERM

# |
# | Print helpers
# | ===========================================
# These are intentional printf-format wrappers: `format` IS the parameter, by
# design, so it can never be a plain literal in the printf call itself. Every
# call site passes a fixed literal (e.g. '%s\n', '\n%s\n\n') -- dynamic values
# only ever go through "${@}" as printf's %s arguments, never as the format
# string itself, so there is no risk of a stray "%" in dynamic data being
# misinterpreted as a format specifier.
print() {
        format="${1:?missing value for print}"
        shift
        if [ -z "${GOGH_NONINTERACTIVE+no}" ]; then
                # shellcheck disable=SC2059
                printf "${format}" "${@}"
        fi
}

prints() {
        print '%s\n' "${@}"
}

printerr() {
        format="${1:?missing value for printerr}"
        shift
        # shellcheck disable=SC2059
        printf "${format}" "${@}" 1>&2
}

printserr() {
        printerr '%s\n' "${@}"
}


# | ===========================================
# | TERMINAL DETECTION
# | ===========================================

# |
# | Detect TERMINAL again in case the theme script was run directly
# | ===========================================
if [[ -z "${TERMINAL:-}" ]]; then

  # |
  # | Check for the terminal name (depending on OS)
  # | ===========================================
  OS="$(uname)"
  if [[ "$TERM" = "xterm-kitty" ]]; then
    TERMINAL="kitty"
  elif [[ "$TERM" = "xterm-ghostty" ]] || [[ "$TERM_PROGRAM" = "ghostty" ]]; then
    TERMINAL="ghostty"
  elif [[ "$OS" = "Darwin" ]]; then
    TERMINAL=$TERM_PROGRAM
  elif [[ "${OS#CYGWIN}" != "${OS}" ]]; then
    TERMINAL="mintty"
  elif [[ "${TERM}" = "linux" ]]; then
    TERMINAL="linux"
  elif [[ "${HOME}" = *com.termux* ]]; then
    TERMINAL="termux"
  else
    # |
    # | Walk up the parent processes until pid is no longer a subshell
    # | ===========================================
    pid="$$"
    # `-o field=` (empty header) suppresses the header without `-h`: `-h`
    # itself triggers BSD-vs-SysV personality detection that some procps-ng
    # versions reject outright ("error: unsupported SysV option") when
    # combined with `-o`/`-p`, even though it works fine on others.
    TERMINAL="$(ps -o comm= -p "$pid")"
    while [[ "${TERMINAL:(-2)}" == "sh" ]]; do
      # `ppid=` is numeric and right-padded by `ps` to its column width, so a
      # short pid can come back with leading spaces -- trim them, or the
      # next `-p "$pid"` gets quoted whitespace and fails ("improper list").
      pid="$(ps -o ppid= -p "$pid")"
      pid="${pid// /}"
      TERMINAL="$(ps -o comm= -p "$pid")"
    done
  fi

  # |
  # | Terminals known by the environment of their shells
  # | ===========================================
  # Other terminals opened from those shells inherit it, so one that was
  # already recognised above wins.
  case "${TERMINAL}" in
    alacritty|blackbox*|contour|cosmic-term|foot|ghostty|gnome-terminal*|guake|\
    io.elementary.t*|kitty|kmscon|konsole|linux|mate-terminal|pantheon-terminal|\
    terminator|termux|tilix|xfce4-terminal|xterm|zellij )
      ;;
    * )
      if [[ "${TERM_PROGRAM:-}" = "WezTerm" ]]; then
        TERMINAL="wezterm"
      elif [[ "${TERM_PROGRAM:-}" = "vscode" ]]; then
        TERMINAL="vscode"
      elif [[ "${TERM_PROGRAM:-}" = "BlackBox" ]]; then
        # Only the Flatpak, whose shells aren't children of Black Box
        TERMINAL="blackbox"
      elif [[ -n "${WT_SESSION:-}" ]] && [[ "${TERM_PROGRAM:-}" != "mintty" ]]; then
        TERMINAL="windows-terminal"
      fi
      ;;
  esac
fi

# |
# | Locate the configuration file of each terminal
# | ===========================================
case "${TERMINAL}" in
  pantheon-terminal|io.elementary.t* )
    if [[ -z "${GS}" ]]; then
      printerr '\n%s\n' "Error gsettings not found"
      printerr '%s\n'   "sudo apt install dconf?"
      printerr '%s\n\n' "or export GS=/path/to/gsettings"
      exit 1
    fi
    ;;

  mintty )
    CFGFILE="${HOME}/.minttyrc"
    if [[ ! -f "${CFGFILE}" ]]; then
      print '\n%s\n' "Warning: Couldn't find an existing configuration file, so one will be created for you."
      print '%s\n\n' "Warning: Are you really running Cygwin's mintty?"
      touch "${CFGFILE}"
    fi
    ;;

  guake|tilix|mate-terminal|gnome-terminal* )
    case "${TERMINAL}" in
      guake|gnome-terminal* )
        if [[ -z "${GS}" ]] && [[ -z "${DCONF}" ]] && [[ -z "${GCONF}" ]]; then
          printerr '\n%s\n' "Error gconftool not found!"
          printerr '%s\n'   "sudo apt install gconftool?"
          printerr '%s\n\n' "or export GCONF=/path/to/gconftool-2/"
          exit 1
        fi
        ;;
    esac
    if [[ -z "${DCONF}" ]]; then
      printerr '\n%s\n' "Error dconf not found"
      printerr '%s\n'   "sudo apt install dconf?"
      printerr '%s\n\n' "or export DCONF=/path/to/dconf"
      exit 1
    fi
    ;;

  alacritty )
    # Same lookup order as Alacritty itself (see `man 5 alacritty`)
    CFGFILE=""
    for candidate in \
      "${XDG_CONFIG_HOME:-${HOME}/.config}/alacritty/alacritty.toml" \
      "${XDG_CONFIG_HOME:-${HOME}/.config}/alacritty.toml" \
      "${HOME}/.config/alacritty/alacritty.toml" \
      "${HOME}/.alacritty.toml"; do
      if [[ -f "${candidate}" ]]; then
        CFGFILE="${candidate}"
        break
      fi
    done
    unset candidate

    if [[ -z "${CFGFILE}" ]]; then
      # Alacritty 0.13 replaced alacritty.yml with alacritty.toml
      for candidate in \
        "${XDG_CONFIG_HOME:-${HOME}/.config}/alacritty/alacritty.yml" \
        "${XDG_CONFIG_HOME:-${HOME}/.config}/alacritty.yml" \
        "${HOME}/.config/alacritty/alacritty.yml" \
        "${HOME}/.alacritty.yml"; do
        if [[ -f "${candidate}" ]]; then
          printerr '\n%s\n' "Error: Found ${candidate}, but Gogh only supports Alacritty 0.13 or newer, which uses alacritty.toml."
          printerr '%s\n\n' "Upgrade Alacritty and run \`alacritty migrate\` to convert your configuration, then try again."
          exit 1
        fi
      done
      unset candidate

      # Alacritty runs fine without a config file, so create an empty one to patch
      CFGFILE="${XDG_CONFIG_HOME:-${HOME}/.config}/alacritty/alacritty.toml"
      if ! mkdir -p "$(dirname "${CFGFILE}")" || ! touch "${CFGFILE}"; then
        printerr '\n%s\n' "Error: Couldn't create a configuration file for Alacritty at ${CFGFILE}."
        exit 1
      fi
    fi
    ;;

  contour )
    CFGFILE="${XDG_CONFIG_HOME:-${HOME}/.config}/contour/contour.yml"
    ;;

  foot )
    CFGFILE="${HOME}/.config/foot/foot.ini"
    if [[ ! -f "${CFGFILE}" ]]; then
      # foot runs fine without a config file, so create an empty one to patch
      if ! mkdir -p "$(dirname "${CFGFILE}")" || ! touch "${CFGFILE}"; then
        printerr '\n%s\n' "Error: Couldn't create a configuration file for foot at ${CFGFILE}."
        exit 1
      fi
    fi
    ;;

  ghostty )
    # |
    # | Locate the Ghostty configuration file
    # | ===========================================
    # Ghostty looks for its configuration in the XDG path first and, on
    # macOS, additionally under Application Support. The file was named
    # `config` up to Ghostty 1.2 and `config.ghostty` from 1.3 onwards --
    # both are still honoured, so prefer whichever the user already has.
    if [[ -z "${GHOSTTY_CONFIG_DIRECTORY:-}" ]]; then
      GHOSTTY_CONFIG_DIRECTORY="${XDG_CONFIG_HOME:-${HOME}/.config}/ghostty"
      if [[ ! -d "${GHOSTTY_CONFIG_DIRECTORY}" ]] &&
         [[ -d "${HOME}/Library/Application Support/com.mitchellh.ghostty" ]]; then
        GHOSTTY_CONFIG_DIRECTORY="${HOME}/Library/Application Support/com.mitchellh.ghostty"
      fi
    fi

    CFGFILE=""
    for candidate in "config.ghostty" "config"; do
      if [[ -f "${GHOSTTY_CONFIG_DIRECTORY}/${candidate}" ]]; then
        CFGFILE="${GHOSTTY_CONFIG_DIRECTORY}/${candidate}"
        break
      fi
    done
    unset candidate

    if [[ -z "${CFGFILE}" ]]; then
      # No config yet -- create one using the current default name
      CFGFILE="${GHOSTTY_CONFIG_DIRECTORY}/config.ghostty"
      print '\n%s\n\n' "Warning: Couldn't find an existing configuration file for Ghostty, so one will be created for you."
      mkdir -p "${GHOSTTY_CONFIG_DIRECTORY}"
      touch "${CFGFILE}"
    fi
    ;;

  kitty )
    if [[ -z "${KITTY_CONFIG_DIRECTORY:-}" ]]; then
      KITTY_CONFIG_DIRECTORY="${HOME}/.config/kitty"
    fi
    CFGFILE="${KITTY_CONFIG_DIRECTORY}/kitty.conf"
    if [[ ! -f "${CFGFILE}" ]]; then
      # Kitty runs fine without a config file, so create an empty one to patch
      if ! mkdir -p "${KITTY_CONFIG_DIRECTORY}" || ! touch "${CFGFILE}"; then
        printerr '\n%s\n' "Error: Couldn't create a configuration file for Kitty at ${CFGFILE}."
        exit 1
      fi
    fi
    ;;

  kmscon )
    if [[ -z "${KMSCON_CONFIG_DIRECTORY:-}" ]]; then
      KMSCON_CONFIG_DIRECTORY="/etc/kmscon"
      CFGFILE="${KMSCON_CONFIG_DIRECTORY}/kmscon.conf"
    fi
    if [[ ! -f "${CFGFILE}" ]]; then
      printerr '\n%s\n' "Error: Couldn't find an existing configuration file for KMSCon."
      exit 1
    fi
    ;;

  konsole )
    CFGFILE="${HOME}/.config/konsolerc"
    if [[ ! -f "${CFGFILE}" ]]; then
      printerr '\n%s\n' "Error: Couldn't find an existing configuration file for Konsole."
      exit 1
    fi
    ;;

  terminator )
    CFGFILE="${XDG_CONFIG_HOME:-${HOME}/.config}/terminator/config"
    if [[ ! -f "${CFGFILE}" ]]; then
      # Terminator runs fine without a config file, so create an empty one to patch
      if ! mkdir -p "$(dirname "${CFGFILE}")" || ! touch "${CFGFILE}"; then
        printerr '\n%s\n' "Error: Couldn't create a configuration file for Terminator at ${CFGFILE}."
        exit 1
      fi
    fi
    ;;

  termux )
    CFGFILE="${HOME}/.termux/colors.properties"
    echo > "${CFGFILE}"
    ;;

  zellij )
    # Same lookup order as Zellij itself, which uses the first directory that
    # exists (see `zellij setup --check`)
    if [[ -z "${ZELLIJ_CONFIG_DIR:-}" ]]; then
      ZELLIJ_CONFIG_DIR="${HOME}/.config/zellij"
      if [[ ! -d "${ZELLIJ_CONFIG_DIR}" ]]; then
        for candidate in \
          "${HOME}/Library/Application Support/org.Zellij-Contributors.Zellij" \
          "${XDG_CONFIG_HOME:-${HOME}/.config}/zellij"; do
          if [[ -d "${candidate}" ]]; then
            ZELLIJ_CONFIG_DIR="${candidate}"
            break
          fi
        done
        unset candidate
      fi
    fi
    CFGFILE="${ZELLIJ_CONFIG_DIR}/config.kdl"
    ;;
esac


# | ===========================================
# | HELPER FUNCTIONS
# | ===========================================

# |
# | Color conversion
# | ===========================================
gnome_color () {

  AA=${1:1:2}
  BB=${1:3:2}
  CC=${1:5:2}

  if [[ -n "${AA:-}" ]]; then
    echo "#${AA}${AA}${BB}${BB}${CC}${CC}"
  fi
}

hexToDec () {
  echo "$((16#${1}))"
}

hexRGBtoDecRGB () {
  R="$(hexToDec "${1:1:2}")"
  G="$(hexToDec "${1:3:2}")"
  B="$(hexToDec "${1:5:2}")"

  echo "${R}" "${G}" "${B}"
}

convertRGBtoMac () {
  local color="${1}"
  set --
  # Word splitting is intentional: "R G B" becomes three arguments.
  # shellcheck disable=SC2046
  set -- $(hexRGBtoDecRGB "${color}")
  R=${1}; shift; G=${1}; shift; B=${1}; shift

  R=$(echo "${R} / 255" | bc -l)
  G=$(echo "${G} / 255" | bc -l)
  B=$(echo "${B} / 255" | bc -l)

  echo "${R}" "${G}" "${B}"
}

# |
# | Configuration entry writers
# | ===========================================
createMinttyEntry () {
  local  name="${1}"
  local color="${2}"
  set --
  # Word splitting is intentional: "R G B" becomes three arguments.
  # shellcheck disable=SC2046
  set -- $(hexRGBtoDecRGB "${color}")
  R=${1}; shift; G=${1}; shift; B=${1}; shift

  echo "${name}=${R},${G},${B}"
}

updateMinttyConfig () {
  local config="${1}"
  local  color="${2}"
  local   name="${3}"

  if grep -q "^${name}=" "${config}"; then
    sed -i -r -e "s/^${name}=.+/$(createMinttyEntry "${name}" "${color}")/g" "${config}"
  else
    createMinttyEntry "${name}" "${color}" >> "${config}"
  fi
}

createKmsconEntry () {
  local  name="${1}"
  local color="${2}"
  set --
  # Word splitting is intentional: "R G B" becomes three arguments.
  # shellcheck disable=SC2046
  set -- $(hexRGBtoDecRGB "${color}")
  R=${1}; shift; G=${1}; shift; B=${1}; shift

  echo "${name}=${R}, ${G}, ${B}"
}

updateKmsconConfig () {
  local config="${1}"
  local  color="${2}"
  local   name="${3}"

  if ! grep -qe "^${name}=.+" "${config}"; then
          createKmsconEntry "${name}" "${color}" >> "${config}"
  fi
}

# Print a foot config with the theme in the color section that foot starts with.
# Colors that are already set are replaced, the missing ones are added. With
# `renamed` set, the old names of the color sections and themes are updated.
updateFootConfig () {
  local config="${1}" renamed="${2}" colors="${3}"

  awk -v renamed="${renamed}" -v colors="${colors}" '
    BEGIN {
      section = "main"
      dark = renamed ? "colors-dark" : "colors"
      light = renamed ? "colors-light" : "colors2"
      active = dark
    }
    renamed && /^[[:space:]]*\[colors2?\]/ {
      if (!sub(/colors2/, light)) sub(/colors/, dark)
    }
    /^[[:space:]]*\[/ {
      section = $0
      gsub(/^[[:space:]]*\[|\].*$/, "", section)
      if (!(section in header)) header[section] = NR
    }
    section == "main" && /^[[:space:]]*initial-color-theme[[:space:]]*=/ {
      if (renamed && !sub(/=[[:space:]]*2/, "=light")) sub(/=[[:space:]]*1/, "=dark")
      active = ($0 ~ (renamed ? "=[[:space:]]*light" : "=[[:space:]]*2")) ? light : dark
    }
    {
      line[NR] = $0
      section_of[NR] = section
    }
    END {
      n = split(colors, color, " ")
      for (i = 1; i <= n; i++) {
        name = color[i]
        sub(/=.*/, "", name)
        found = 0
        for (j = 1; j <= NR; j++)
          if (section_of[j] == active && line[j] ~ ("^[[:space:]]*" name "[[:space:]]*=")) {
            line[j] = color[i]
            found = 1
          }
        if (!found) missing = missing "\n" color[i]
      }
      if (active in header) line[header[active]] = line[header[active]] missing
      for (i = 1; i <= NR; i++) print line[i]
      if (!(active in header)) print (NR ? "\n" : "") "[" active "]" missing
    }
  ' "${config}"
}

updateTermuxConfig() {
  local config="${1}"
  local  color="${2,,}"
  local   name="${3}"

  echo "${name}=${color}" >> "${config}"
}

# Copy a config file to <file>.<timestamp> before Gogh changes it, unless
# it's empty (Gogh just created it). Several changes within one second,
# e.g. when applying many themes, keep the first backup: the one with the
# user's original content.
backupConfig () {
  local config="${1}"
  local backup

  [[ -s "${config}" ]] || return 0
  backup="${config}.$(date +%Y%m%d_%H%M%S)"
  if [[ ! -e "${backup}" ]]; then
    cp "${config}" "${backup}" || return 1
    prints "Backup created at ${backup}"
  fi
}

# Print an Alacritty config with its [colors.primary], [colors.normal] and
# [colors.bright] tables commented out, so an imported theme isn't
# overridden by them (the importing file is loaded last).
disableAlacrittyColorTables () {
  local config="${1}"

  awk '
    /^[[:space:]]*\[/ {
      in_colors = ($0 ~ /^[[:space:]]*\[[[:space:]]*colors\.(primary|normal|bright)[[:space:]]*\][[:space:]]*(#.*)?$/)
    }
    in_colors && $0 !~ /^[[:space:]]*(#.*)?$/ { print "# Disabled by Gogh: " $0; next }
    { print }
  ' "${config}"
}

# Print the lines of an Alacritty config that still set primary, normal or
# bright colors in a form disableAlacrittyColorTables doesn't handle
# (dotted keys or inline tables).
findOtherAlacrittyColors () {
  local config="${1}"

  awk '
    /^[[:space:]]*\[/ {
      table = $0
      sub(/^[[:space:]]*\[+[[:space:]]*/, "", table)
      sub(/[[:space:]]*\].*$/, "", table)
      next
    }
    (table == "" && /^[[:space:]]*colors[[:space:]]*(\.[[:space:]]*(primary|normal|bright)|=)/) ||
    (table == "colors" && /^[[:space:]]*(primary|normal|bright)[[:space:]]*[.=]/) { print FNR ": " $0 }
  ' "${config}"
}

# Print an Alacritty config with `entry` (a quoted path) added as the last
# import, so it wins over any other import, unless the import array already
# has it. `key` is "general.import" for
# Alacritty 0.14+ or "import" for 0.13. Exits 3 when the import can't be
# added safely (`general` is an inline table, or the array never closes).
addAlacrittyImport () {
  local config="${1}"
  local entry="${2}"
  local key="${3}"

  awk -v entry="${entry}" -v key="${key}" '
    function rtrim(s) { sub(/[[:space:]]+$/, "", s); return s }
    # Drop a trailing comment: a "#" outside of a quoted string
    function code(s,   i, ch, quote) {
      quote = ""
      for (i = 1; i <= length(s); i++) {
        ch = substr(s, i, 1)
        if (quote == "\"" && ch == "\\") { i++; continue }
        if (quote != "") { if (ch == quote) quote = ""; continue }
        if (ch == "\"" || ch == "'\''") { quote = ch; continue }
        if (ch == "#") return rtrim(substr(s, 1, i - 1))
      }
      return s
    }
    # Insert entry before the last "]" of line n
    function insert_before_bracket(n,   c, comment, p, i, before, sep) {
      c = code(line[n]); comment = substr(line[n], length(c) + 1)
      for (i = length(c); i > 0; i--) if (substr(c, i, 1) == "]") { p = i; break }
      before = rtrim(substr(c, 1, p - 1))
      if (before ~ /\[$/) sep = ""
      else if (before ~ /,$/) sep = " "
      else sep = ", "
      line[n] = before sep entry substr(c, p) comment
    }
    { line[NR] = $0 }
    END {
      table = ""; imp = 0; general = 0
      for (i = 1; i <= NR; i++) {
        l = line[i]
        if (l ~ /^[[:space:]]*\[\[/) { table = "[[]]"; continue }
        if (l ~ /^[[:space:]]*\[/) {
          table = l
          sub(/^[[:space:]]*\[[[:space:]]*/, "", table)
          sub(/[[:space:]]*\].*$/, "", table)
          if (table == "general" && !general) general = i
          continue
        }
        if (table == "" && l ~ /^[[:space:]]*general[[:space:]]*=/) exit 3
        if ((table == "" && l ~ /^[[:space:]]*(general[[:space:]]*\.[[:space:]]*)?import[[:space:]]*=/) ||
            (table == "general" && l ~ /^[[:space:]]*import[[:space:]]*=/)) { imp = i; break }
      }

      if (imp) {
        # Find the line that closes the array
        for (c = imp; c <= NR; c++) if (rtrim(code(line[c])) ~ /\]$/) break
        if (c > NR) exit 3
        # Already imported: leave the config as it is
        for (i = imp; i <= c; i++)
          if (index(code(line[i]), entry)) { for (i = 1; i <= NR; i++) print line[i]; exit }
        if (c > imp && code(line[c]) ~ /^[[:space:]]*\]/) {
          # "]" on its own line: make sure the last element ends with a comma
          for (k = c - 1; k > imp && rtrim(code(line[k])) == ""; k--) ;
          last = rtrim(code(line[k]))
          if (last !~ /[\[,]$/) line[k] = last "," substr(line[k], length(code(line[k])) + 1)
          line[c] = "  " entry ",\n" line[c]
        } else {
          insert_before_bracket(c)
        }
      } else if (key == "general.import" && general) {
        line[general] = line[general] "\n# Added by Gogh\nimport = [" entry "]"
      } else {
        added = "# Added by Gogh\n" key " = [" entry "]"
        if (NR == 0) { print added; exit }
        line[1] = added "\n\n" line[1]
      }
      for (i = 1; i <= NR; i++) print line[i]
    }
  ' "${config}"
}

# Print a COSMIC Terminal color scheme map with the scheme `name` set to `body`
# (its RON fields), replacing the entry of that name or adding one with the next
# free id. Every other entry is copied as it is. Exits 3 on anything but the
# exact layout COSMIC itself writes: the map holds all the user's schemes, and
# COSMIC drops them if it can't parse the file.
setCosmicScheme () {
  local config="${1}"
  local name="${2}"
  local body="${3}"

  [[ -s "${config}" ]] || config=/dev/null

  # Through the environment because `awk -v` would process backslashes
  SCHEME_NAME="        name: \"${name}\"," SCHEME_BODY="${body}" awk '
    function fail() { failed = 1; exit 3 }
    function entry(id) { return "    " id ": (\n" ENVIRON["SCHEME_BODY"] "\n    ),\n" }
    NR == 1 && $0 == "{}" { closed = 1; next }
    NR == 1 { if ($0 != "{") fail(); next }
    closed { fail() }
    !inside && $0 == "}" { closed = 1; next }
    !inside && /^    [0-9]+: \($/ {
      id = $1; sub(/:$/, "", id)
      if (id + 0 >= next_id) next_id = id + 1
      inside = 1; section = ours = 0; block = $0 "\n"
      next
    }
    !inside { fail() }
    $0 == "    )," {
      if (section) fail()
      if (!ours) out = out block $0 "\n"
      else if (!done) { out = out entry(id); done = 1 }
      inside = 0
      next
    }
    (!section && /^        [a-z_]+: ".*",$/) || (section && /^            [a-z]+: "#[0-9A-Fa-f]+",$/) ||
    (!section && /^        (normal|bright|dim): \($/) || (section && /^        \),$/) {
      if (/\($/) section = 1
      if (/^        \)/) section = 0
      if ($0 == ENVIRON["SCHEME_NAME"]) ours = 1
      block = block $0 "\n"
      next
    }
    { fail() }
    END {
      if (failed || (NR && !closed)) exit 3
      if (!done) out = out entry(next_id + 0)
      printf "{\n%s}", out
    }
  ' "${config}"
}

# Succeed if a Terminator config has `profile` under its [profiles] section
terminatorProfileExists () {
  local config="${1}"
  local profile="${2}"

  awk -v profile="${profile}" '
    function name(l) {
      sub(/^[[:space:]]*\[+[[:space:]]*/, "", l)
      sub(/[[:space:]]*\]+[[:space:]]*(#.*)?$/, "", l)
      return l
    }
    /^[[:space:]]*\[\[\[/ { next }
    /^[[:space:]]*\[\[/ { if (section == "profiles" && name($0) == profile) found = 1; next }
    /^[[:space:]]*\[/ { section = name($0) }
    END { exit !found }
  ' "${config}"
}

# Print a Terminator config with `profile` (under [profiles], not the
# [[default]] of [layouts]) set to the given colors. A missing [profiles]
# section or profile is created; a new profile starts as a copy of
# [[default]] when copy_default is "yes". Other settings are kept.
updateTerminatorProfile () {
  local config="${1}"
  local profile="${2}"
  local copy_default="${3}"
  local background="${4}"
  local foreground="${5}"
  local palette="${6}"

  awk -v profile="${profile}" -v copy="${copy_default}" \
      -v bg="${background}" -v fg="${foreground}" -v palette="${palette}" '
    function name(l) {
      sub(/^[[:space:]]*\[+[[:space:]]*/, "", l)
      sub(/[[:space:]]*\]+[[:space:]]*(#.*)?$/, "", l)
      return l
    }
    function level(l) {
      if (l ~ /^[[:space:]]*\[\[\[/) return 3
      if (l ~ /^[[:space:]]*\[\[/) return 2
      if (l ~ /^[[:space:]]*\[/) return 1
      return 0
    }
    # Last line of the section or subsection whose header is at `start`
    function block_end(start, max_level,   j, lv) {
      for (j = start + 1; j <= NR; j++) {
        lv = level(line[j])
        if (lv && lv <= max_level) return j - 1
      }
      return NR
    }
    function is_key(l,   k) {
      for (k = 1; k <= nkeys; k++)
        if (l ~ ("^[[:space:]]*" key[k] "[[:space:]]*=")) return k
      return 0
    }
    function key_lines(indent,   k, out) {
      out = ""
      for (k = 1; k <= nkeys; k++) out = out (k > 1 ? "\n" : "") indent key[k] " = " val[k]
      return out
    }
    { line[NR] = $0 }
    END {
      nkeys = 4
      key[1] = "use_theme_colors"; val[1] = "False"
      key[2] = "background_color"; val[2] = "\"" bg "\""
      key[3] = "foreground_color"; val[3] = "\"" fg "\""
      key[4] = "palette";          val[4] = "\"" palette "\""

      section = ""; profiles = 0; target = 0; default_profile = 0
      for (i = 1; i <= NR; i++) {
        lv = level(line[i])
        if (lv == 1) {
          section = name(line[i])
          if (section == "profiles" && !profiles) profiles = i
        } else if (lv == 2 && section == "profiles") {
          if (name(line[i]) == profile && !target) target = i
          if (name(line[i]) == "default" && !default_profile) default_profile = i
        }
      }

      if (target) {
        # Existing profile: replace each key in place, add the missing ones
        last = block_end(target, 2)
        for (i = target + 1; i <= NR && i <= last; i++) {
          k = is_key(line[i])
          if (!k) continue
          if (done[k]) { skip[i] = 1; continue }
          indent = line[i]; sub(/[^[:space:]].*$/, "", indent)
          line[i] = indent key[k] " = " val[k]
          done[k] = 1
        }
        indent = line[target]; sub(/[^[:space:]].*$/, "", indent)
        for (k = 1; k <= nkeys; k++)
          if (!done[k]) line[target] = line[target] "\n" indent "  " key[k] " = " val[k]
      } else {
        block = "  [[" profile "]]"
        if (copy == "yes" && default_profile) {
          last = block_end(default_profile, 2)
          for (i = default_profile + 1; i <= last; i++)
            if (!is_key(line[i]) && line[i] ~ /[^[:space:]]/) block = block "\n" line[i]
        }
        block = block "\n" key_lines("    ")
        if (profiles) {
          # Add it after the last non-blank line of [profiles]
          last = block_end(profiles, 1)
          while (last > profiles && line[last] !~ /[^[:space:]]/) last--
          line[last] = line[last] "\n" block
        } else {
          if (NR) line[NR] = line[NR] "\n"
          else NR = 1
          line[NR] = line[NR] "[profiles]\n" block
        }
      }

      for (i = 1; i <= NR; i++) if (!skip[i]) print line[i]
    }
  ' "${config}"
}

createKonsoleEntry () {
  local   name="${1}"
  local  color="${2}"
  set --
  # Word splitting is intentional: "R G B" becomes three arguments.
  # shellcheck disable=SC2046
  set -- $(hexRGBtoDecRGB "${color}")
  R=${1}; shift; G=${1}; shift; B=${1}; shift

  echo -e "[$name]\nColor=${R},${G},${B}\n"
}

createKonsoleTriple () {
  local   name="${1}"
  # Normal and faint
  local colorn="${2}"
  # Intense
  local colori="${3}"

  createKonsoleEntry "${name}" "${colorn}"
  createKonsoleEntry "${name}Faint" "${colorn}"
  createKonsoleEntry "${name}Intense" "${colori}"
}

convertNameAndRGBtoITerm() {
  local  name="${1}"
  local color="${2}"
  set --
  # Word splitting is intentional: "R G B" becomes three arguments.
  # shellcheck disable=SC2046
  set -- $(convertRGBtoMac "${color}")
  R=${1}; shift; G=${1}; shift; B=${1}; shift

  echo "<key>${name}</key><dict><key>Blue Component</key><real>${B}</real><key>Green Component</key><real>${G}</real><key>Red Component</key><real>${R}</real></dict>"
}

# |
# | dconf, gconf and gsettings helpers
# | ===========================================
dset() {
  local key="${1}"; shift
  local val="${1}"

  "${DCONF}" write "${PROFILE_KEY}/${key}" "${val}"
}

# Because `dconf` still doesn't have "append"
dlist_append() {
  local key="${1}"; shift
  local val="${1}"; shift
  local entries

  entries="$(
  {
    "${DCONF}" read "${key}" | tr -d "[]" | tr , "\n" | grep -F -v "${val}"
    echo "'${val}'"
  } | head -c-1 | tr "\n" ,
  )"

  "${DCONF}" write "${key}" "[${entries}]"
}

# GNOME/MATE/Tilix all ship their profile list as a schema default, so it
# reads back empty from `dconf` under the exact same conditions as the
# default profile itself -- confirmed empirically (fresh installs of all
# three) that both keys are empty together, not just the default one. Seed
# the list from `gsettings` before `dlist_append()` reads it, or it silently
# drops the pre-existing profile instead of appending to it.
seed_profile_list_from_gsettings() {
  local dconf_key="${1}"
  local gs_schema="${2}"
  local gs_key="${3}"
  local list

  [[ -n "${GS}" ]] || return 0
  [[ -z "$(${DCONF} read "${dconf_key}")" ]] || return 0

  list="$(${GS} get "${gs_schema}" "${gs_key}")"
  [[ -n "${list}" ]] && "${DCONF}" write "${dconf_key}" "${list}"
}

gcset() {
  local type="${1}"; shift
  local  key="${1}";  shift
  local  val="${1}"

  "${GCONF}" --set --type "${type}" "${PROFILE_KEY}/${key}" -- "${val}"
}

# Because `gconftool` doesn't have "append"
glist_append() {
  local type="${1}"; shift
  local key="${1}";  shift
  local val="${1}";  shift
  local entries

  entries="$(
  {
    "${GCONF}" --get "${key}" | tr -d "[]" | tr , "\n" | grep -F -v "${val}"
    echo "${val}"
  } | head -c-1 | tr "\n" ,
  )"

  "${GCONF}" --set --type list --list-type "${type}" "${key}" "[${entries}]"
}

gset() {
  local key="${1}"; shift
  local val="${1}"

  "${GS}" set "${PROFILE_KEY}" "${key}" "${val}"
}

set_theme() {
  dset visible-name                    "'${PROFILE_NAME}'"
  dset background-color                "'${BACKGROUND_COLOR}'"
  dset foreground-color                "'${FOREGROUND_COLOR}'"
  dset cursor-colors-set               "true"
  dset cursor-background-color         "'${CURSOR_COLOR}'"
  dset cursor-foreground-color         "'${BACKGROUND_COLOR}'"

  if [[ -n "${HIGHLIGHT_BG_COLOR:-}" ]]; then
    dset   highlight-colors-set        "true"
    dset   highlight-background-color  "'${HIGHLIGHT_BG_COLOR}'"
    if [[ -n "${HIGHLIGHT_FG_COLOR:-}" ]]; then
      dset   highlight-foreground-color  "'${HIGHLIGHT_FG_COLOR}'"
    fi
  else
    dset   highlight-colors-set        "false"
  fi

  if [[ -n "${BOLD_COLOR:-}" ]]; then
    dset   bold-color                  "'${BOLD_COLOR}'"
    dset   bold-color-same-as-fg       "false"
  else
    dset   bold-color                  "'${FOREGROUND_COLOR}'"
    dset   bold-color-same-as-fg       "true"
  fi
  dset     use-theme-colors            "false"
  dset     use-theme-background        "false"
  dset     use-theme-transparency      "${USE_SYS_TRANSPARENCY:-false}"
}

legacy_set_theme() {
  gcset string visible_name            "${PROFILE_NAME}"
  gcset string background_color        "${BACKGROUND_COLOR}"
  gcset string foreground_color        "${FOREGROUND_COLOR}"

  if [[ -n "${BOLD_COLOR:-}" ]]; then
    gcset string bold_color            "${BOLD_COLOR}"
    gcset bool   bold_color_same_as_fg "false"
  else
    gcset string bold_color            "${FOREGROUND_COLOR}"
    gcset bool   bold_color_same_as_fg "true"
  fi
  gcset bool     use_theme_colors      "false"
  gcset bool     use_theme_background  "false"
}


# | ===========================================
# | COLOR PREVIEW
# | ===========================================

# |
# | Preview theme colors without applying them on truecolor terminals
# | ===========================================
if [[ "${COLORTERM:-}" == "truecolor" ]] || [[ "${COLORTERM:-}" == "24bit" ]]; then
  # `gogh_colors` has been moved here to avoid multiple definitions
  function gogh_colors () {
    # Build up the color string to avoid visual rendering
    local color_str
    # Note: {01..16} does not work on macOS
    for c in $(seq -s " " -w 16); do
      local color="COLOR_$c"
      # Word splitting is intentional: "R G B" becomes three arguments.
      # shellcheck disable=SC2046
      set -- $(hexRGBtoDecRGB "${!color}")
      color_str+="\033[38;2;${1};${2};${3}m█████$(tput sgr0)"
      [[ ${GOGH_DRY_RUN:-0} -eq 1 ]] && export "DEMO_COLOR_$c=\033[38;2;${1};${2};${3}m"
      # New line
      [[ "$c" == "08" ]] && color_str+="\n"
    done
    print '\n%b\n\n\n' "${color_str}"
    unset color_str
  }
else
  function gogh_colors () {
    # Build up the color string to avoid visual rendering
    local color_str
    for c in {0..15}; do
      color_str+="$(tput setaf "$c")█████$(tput sgr0)"
      # New line
      [[ $c == 7 ]] && color_str+="\n"
    done
    print '\n%b\n\n' "${color_str}"
    unset color_str
  }
fi

# |
# | Print theme colors
# | ===========================================
gogh_colors
if [[ ${GOGH_DRY_RUN:-0} -eq 1 ]]; then
  color
  # End here if dry run was initiated
  exit 0
fi


# | ===========================================
# | TERMINAL APPLY FUNCTIONS
# | ===========================================

# |
# | Applying values on elementary/Pantheon Terminal
# | ===========================================
apply_elementary() {
  local BG_COLOR="${BACKGROUND_COLOR}"

  # If the background color is in the format #rrggbb, convert it to
  # rgba(r,g,b,0.95). This makes it 5% transparent, which is the default in
  # elementary OS.
  if [[ ${BACKGROUND_COLOR} =~ ^#[[:xdigit:]]{6}$ ]]; then
    local R="$((16#${BACKGROUND_COLOR:1:2}))"
    local G="$((16#${BACKGROUND_COLOR:3:2}))"
    local B="$((16#${BACKGROUND_COLOR:5:2}))"
    BG_COLOR="rgba($R,$G,$B,0.95)"
  fi

  gset background   "${BG_COLOR}"
  gset foreground   "${FOREGROUND_COLOR}"
  gset cursor-color "${CURSOR_COLOR}"
  gset palette      "${COLOR_01}:${COLOR_02}:${COLOR_03}:${COLOR_04}:${COLOR_05}:${COLOR_06}:${COLOR_07}:${COLOR_08}:${COLOR_09}:${COLOR_10}:${COLOR_11}:${COLOR_12}:${COLOR_13}:${COLOR_14}:${COLOR_15}:${COLOR_16}"
}

# |
# | Applying values on mintty (cygwin)
# | ===========================================
apply_cygwin() {
  prints "Patching mintty configuration file (${CFGFILE}) with new colors..."

  updateMinttyConfig "$CFGFILE" "$COLOR_01"         "Black"
  updateMinttyConfig "$CFGFILE" "$COLOR_02"         "Red"
  updateMinttyConfig "$CFGFILE" "$COLOR_03"         "Green"
  updateMinttyConfig "$CFGFILE" "$COLOR_04"         "Yellow"
  updateMinttyConfig "$CFGFILE" "$COLOR_05"         "Blue"
  updateMinttyConfig "$CFGFILE" "$COLOR_06"         "Magenta"
  updateMinttyConfig "$CFGFILE" "$COLOR_07"         "Cyan"
  updateMinttyConfig "$CFGFILE" "$COLOR_08"         "White"

  updateMinttyConfig "$CFGFILE" "$COLOR_09"         "BoldBlack"
  updateMinttyConfig "$CFGFILE" "$COLOR_10"         "BoldRed"
  updateMinttyConfig "$CFGFILE" "$COLOR_11"         "BoldGreen"
  updateMinttyConfig "$CFGFILE" "$COLOR_12"         "BoldYellow"
  updateMinttyConfig "$CFGFILE" "$COLOR_13"         "BoldBlue"
  updateMinttyConfig "$CFGFILE" "$COLOR_14"         "BoldMagenta"
  updateMinttyConfig "$CFGFILE" "$COLOR_15"         "BoldCyan"
  updateMinttyConfig "$CFGFILE" "$COLOR_16"         "BoldWhite"

  updateMinttyConfig "$CFGFILE" "$BACKGROUND_COLOR" "Backgroundcolor"
  updateMinttyConfig "$CFGFILE" "$FOREGROUND_COLOR" "Foregroundcolor"
  updateMinttyConfig "$CFGFILE" "$CURSOR_COLOR"     "Cursorcolor"

  prints "Done - please reopen your Cygwin terminal to see the changes"
}

# |
# | Applying values on Alacritty
# | ===========================================
# Alacritty can import other TOML files, so the theme goes into its own
# gogh.toml next to alacritty.toml, and the user's configuration only gets
# one import entry. The importing file is loaded after its imports, so color
# tables left in alacritty.toml (e.g. by Gogh's old Python helper) would win
# over the theme -- those get commented out, after a backup.
apply_alacritty() {
  local theme_file import_path import_key version new_config other_colors status

  theme_file="$(dirname "${CFGFILE}")/gogh.toml"
  # Keep the import portable across machines when it lives under $HOME.
  # The tilde is literal on purpose: Alacritty expands it when reading.
  if [[ "${theme_file}" == "${HOME}/"* ]]; then
    # shellcheck disable=SC2088
    import_path="~/${theme_file#"${HOME}/"}"
  else
    import_path="${theme_file}"
  fi

  # Alacritty 0.14 moved `import` under [general]; 0.13 only reads it at
  # the top level. Newer versions still read the top-level key, with a
  # deprecation warning, so it's the fallback when the version can't be
  # detected (e.g. when applying over SSH with TERMINAL=alacritty).
  import_key="import"
  version="$(alacritty --version 2>/dev/null || true)"
  if [[ "${version}" =~ ([0-9]+)\.([0-9]+) ]]; then
    if (( BASH_REMATCH[1] > 0 || BASH_REMATCH[2] >= 14 )); then
      import_key="general.import"
    fi
  else
    prints "Couldn't detect the Alacritty version: using the top-level import, read by every version (0.14+ reports it as deprecated)"
  fi

  prints "Writing Alacritty color theme file (${theme_file})..."

  if ! {
    echo "# Color theme: ${PROFILE_NAME}"
    echo "# Auto-generated by Gogh (https://Gogh-Co.github.io/Gogh/)"
    echo ""
    echo "[colors.primary]"
    echo "background = \"${BACKGROUND_COLOR}\""
    echo "foreground = \"${FOREGROUND_COLOR}\""
    echo ""
    echo "[colors.normal]"
    echo "black = \"${COLOR_01}\""
    echo "red = \"${COLOR_02}\""
    echo "green = \"${COLOR_03}\""
    echo "yellow = \"${COLOR_04}\""
    echo "blue = \"${COLOR_05}\""
    echo "magenta = \"${COLOR_06}\""
    echo "cyan = \"${COLOR_07}\""
    echo "white = \"${COLOR_08}\""
    echo ""
    echo "[colors.bright]"
    echo "black = \"${COLOR_09}\""
    echo "red = \"${COLOR_10}\""
    echo "green = \"${COLOR_11}\""
    echo "yellow = \"${COLOR_12}\""
    echo "blue = \"${COLOR_13}\""
    echo "magenta = \"${COLOR_14}\""
    echo "cyan = \"${COLOR_15}\""
    echo "white = \"${COLOR_16}\""
  } > "${theme_file}"; then
    printerr '\n%s\n' "Error: Couldn't write ${theme_file}."
    exit 1
  fi

  if ! new_config="$(mktemp -t gogh.alacritty.XXXXXX)" ||
     ! disableAlacrittyColorTables "${CFGFILE}" > "${new_config}"; then
    printerr '\n%s\n' "Error: Couldn't read ${CFGFILE}."
    exit 1
  fi

  status=0
  addAlacrittyImport "${new_config}" "\"${import_path}\"" "${import_key}" > "${new_config}.import" || status=$?
  if (( status != 0 )); then
    rm -f "${new_config}" "${new_config}.import"
    printerr '\n%s\n' "Error: Couldn't add the theme import to ${CFGFILE} automatically."
    printerr '%s\n\n' "Add \"${import_path}\" to ${import_key} in that file, then try again."
    exit 1
  fi
  mv "${new_config}.import" "${new_config}"

  if ! cmp -s "${CFGFILE}" "${new_config}"; then
    if ! backupConfig "${CFGFILE}" || ! cat "${new_config}" > "${CFGFILE}"; then
      rm -f "${new_config}"
      printerr '\n%s\n' "Error: Couldn't update ${CFGFILE}."
      exit 1
    fi
    prints "Updated ${CFGFILE} to import the theme"
  fi
  rm -f "${new_config}"

  other_colors="$(findOtherAlacrittyColors "${CFGFILE}")"
  if [[ -n "${other_colors}" ]]; then
    print '\n%s\n%s\n\n' "Warning: ${CFGFILE} still sets colors that override the theme:" "${other_colors}"
  fi

  prints "Done - Alacritty reloads its configuration automatically"
}

# |
# | Applying values on Terminator
# | ===========================================
# Terminator has no include mechanism, so the colors are written into one
# profile of its config: `default` unless another one is chosen. A profile
# that doesn't exist yet is created, optionally as a copy of `default`; an
# existing one keeps all its other settings.
apply_terminator() {
  local profile="default" copy_default="no" answer new_config

  if [[ -z "${GOGH_NONINTERACTIVE+no}" ]]; then
    read -r -p "Enter profile to update/create [default]: " answer
    # Profile names become [[section]] headers: drop accents and brackets
    answer="$(printf '%s' "${answer}" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null || printf '%s' "${answer}")"
    answer="${answer//[\[\]]/}"
    answer="${answer#"${answer%%[![:space:]]*}"}"
    answer="${answer%"${answer##*[![:space:]]}"}"
    if [[ -n "${answer}" && "${answer,,}" != "default" ]]; then
      profile="${answer}"
    fi
  fi

  if [[ "${profile}" != "default" ]] && ! terminatorProfileExists "${CFGFILE}" "${profile}"; then
    copy_default="yes"
    if [[ -z "${GOGH_NONINTERACTIVE+no}" ]]; then
      while true; do
        read -r -p "Copy the rest of the settings from the default profile? [Y/n] " answer
        case "${answer,,}" in
          ""|y|yes) break ;;
          n|no) copy_default="no"; break ;;
          *) prints "Please answer Y or N." ;;
        esac
      done
    fi
  fi

  if ! new_config="$(mktemp -t gogh.terminator.XXXXXX)" ||
     ! updateTerminatorProfile "${CFGFILE}" "${profile}" "${copy_default}" \
       "${BACKGROUND_COLOR}" "${FOREGROUND_COLOR}" \
       "${COLOR_01}:${COLOR_02}:${COLOR_03}:${COLOR_04}:${COLOR_05}:${COLOR_06}:${COLOR_07}:${COLOR_08}:${COLOR_09}:${COLOR_10}:${COLOR_11}:${COLOR_12}:${COLOR_13}:${COLOR_14}:${COLOR_15}:${COLOR_16}" \
       > "${new_config}"; then
    printerr '\n%s\n' "Error: Couldn't read ${CFGFILE}."
    exit 1
  fi

  if ! cmp -s "${CFGFILE}" "${new_config}"; then
    if ! backupConfig "${CFGFILE}" || ! cat "${new_config}" > "${CFGFILE}"; then
      rm -f "${new_config}"
      printerr '\n%s\n' "Error: Couldn't update ${CFGFILE}."
      exit 1
    fi
  fi
  rm -f "${new_config}"

  prints "Done - saved to the \"${profile}\" profile; close and reopen Terminator to see the changes"
}

# |
# | Applying values on Contour
# | ===========================================
# Contour loads `colorschemes/<name>.yml` next to its configuration file when
# a profile names a scheme that contour.yml doesn't define, so writing that
# file is enough to register the theme. Selecting it is left to the user: a
# profile in contour.yml can take its colors from a name, a light/dark pair
# or an inline map, which can't be edited safely without a YAML parser.
apply_contour() {
  local scheme_dir scheme_name scheme_file

  scheme_dir="$(dirname "${CFGFILE}")/colorschemes"
  scheme_name="Gogh ${PROFILE_NAME}"
  scheme_file="${scheme_dir}/${scheme_name}.yml"

  prints "Installing Contour color scheme (${scheme_file})..."

  if ! mkdir -p "${scheme_dir}" || ! {
    echo "# Color theme: ${PROFILE_NAME}"
    echo "# Auto-generated by Gogh (https://Gogh-Co.github.io/Gogh/)"
    echo ""
    echo "default:"
    echo "  background: '${BACKGROUND_COLOR}'"
    echo "  foreground: '${FOREGROUND_COLOR}'"
    echo ""
    echo "cursor:"
    echo "  default: '${CURSOR_COLOR}'"
    echo "  text: CellBackground"

    if [[ -n "${HIGHLIGHT_BG_COLOR:-}" ]]; then
      echo ""
      echo "selection:"
      echo "  background: '${HIGHLIGHT_BG_COLOR}'"
      echo "  foreground: '${HIGHLIGHT_FG_COLOR:-CellForeground}'"
    fi

    echo ""
    echo "normal:"
    echo "  black: '${COLOR_01}'"
    echo "  red: '${COLOR_02}'"
    echo "  green: '${COLOR_03}'"
    echo "  yellow: '${COLOR_04}'"
    echo "  blue: '${COLOR_05}'"
    echo "  magenta: '${COLOR_06}'"
    echo "  cyan: '${COLOR_07}'"
    echo "  white: '${COLOR_08}'"
    echo ""
    echo "bright:"
    echo "  black: '${COLOR_09}'"
    echo "  red: '${COLOR_10}'"
    echo "  green: '${COLOR_11}'"
    echo "  yellow: '${COLOR_12}'"
    echo "  blue: '${COLOR_13}'"
    echo "  magenta: '${COLOR_14}'"
    echo "  cyan: '${COLOR_15}'"
    echo "  white: '${COLOR_16}'"
  } > "${scheme_file}"; then
    printerr '\n%s\n' "Error: Couldn't write ${scheme_file}."
    exit 1
  fi

  prints "Done - \"${scheme_name}\" is now available in Contour"
  prints ""
  prints "To use it, set it as the colors of your profile in ${CFGFILE}:"
  prints "    colors: \"${scheme_name}\""
}

# |
# | Applying values on COSMIC Terminal
# | ===========================================
# COSMIC Terminal keeps one file per setting and reloads them when they change.
# The dark and light modes have separate schemes; the theme is set on both, so
# it shows whichever mode is active.
apply_cosmic() {
  local config_dir scheme_name body section offset color i mode staging
  local names=(black red green yellow blue magenta cyan white)

  config_dir="${XDG_CONFIG_HOME:-${HOME}/.config}/cosmic/com.system76.CosmicTerm/v1"
  # Escaped as COSMIC does, to find the entry again after COSMIC rewrites it
  scheme_name="Gogh ${PROFILE_NAME}"
  scheme_name="${scheme_name//\\/\\\\}"
  scheme_name="${scheme_name//\"/\\\"}"
  scheme_name="${scheme_name//\'/\\\'}"

  # A single invalid color would make COSMIC reject the whole file
  for color in BACKGROUND_COLOR FOREGROUND_COLOR CURSOR_COLOR COLOR_{01..16}; do
    if [[ ! "${!color}" =~ ^#[[:xdigit:]]{6}$ ]]; then
      printerr '\n%s\n' "Error: ${color} is not a #RRGGBB color: \"${!color}\"."
      exit 1
    fi
  done

  body="        name: \"${scheme_name}\",
        foreground: \"${FOREGROUND_COLOR}\",
        background: \"${BACKGROUND_COLOR}\",
        cursor: \"${CURSOR_COLOR}\",
        bright_foreground: \"${FOREGROUND_COLOR}\",
        dim_foreground: \"${FOREGROUND_COLOR}\","
  # Without the `dim` colors, COSMIC draws faint text in black
  for section in normal bright dim; do
    offset=1
    [[ "${section}" == "bright" ]] && offset=9
    body+=$'\n'"        ${section}: ("
    for i in {0..7}; do
      color="$(printf 'COLOR_%02d' "$((i + offset))")"
      body+=$'\n'"            ${names[i]}: \"${!color}\","
    done
    body+=$'\n'"        ),"
  done

  prints "Adding the color scheme to COSMIC Terminal (${config_dir})..."

  # Prepare every file before changing any, in the same directory so that `mv`
  # replaces them atomically. COSMIC ignores `.atomicwrite*`.
  if ! mkdir -p "${config_dir}" || ! staging="$(mktemp -d "${config_dir}/.atomicwrite-gogh.XXXXXX")"; then
    printerr '\n%s\n' "Error: Couldn't write to ${config_dir}."
    exit 1
  fi

  for mode in dark light; do
    if ! setCosmicScheme "${config_dir}/color_schemes_${mode}" "${scheme_name}" "${body}" \
         > "${staging}/color_schemes_${mode}" ||
       ! printf '"%s"' "${scheme_name}" > "${staging}/syntax_theme_${mode}"; then
      rm -rf "${staging}"
      printerr '\n%s\n' "Error: Couldn't add the scheme to ${config_dir}/color_schemes_${mode} safely, so nothing was changed."
      exit 1
    fi
  done

  for mode in dark light; do
    # When applying several themes, only the first one backs up
    if { [[ "${LOOP:-1}" -gt 1 ]] || backupConfig "${config_dir}/color_schemes_${mode}"; } &&
       mv "${staging}/color_schemes_${mode}" "${staging}/syntax_theme_${mode}" "${config_dir}/"; then
      continue
    fi
    rm -rf "${staging}"
    printerr '\n%s\n' "Error: Couldn't update ${config_dir}."
    exit 1
  done
  rmdir "${staging}"

  prints "Done - COSMIC Terminal reloads its configuration automatically"
  prints "Profiles with their own color scheme keep it: choose \"Gogh ${PROFILE_NAME}\" there to change them"
}

# |
# | Applying values on Black Box
# | ===========================================
# Black Box reads Tilix-like JSON schemes. If two share a name its own one
# wins, hence the prefix.
apply_blackbox() {
  local schemes_dir scheme_name scheme_file key
  local settings=("${GS:-gsettings}")

  # Black Box tells its shells where the schemes go
  schemes_dir="${BLACKBOX_THEMES_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/blackbox/schemes}"
  scheme_name="Gogh ${PROFILE_NAME}"
  scheme_file="${schemes_dir}/${scheme_name}.json"

  # The Flatpak keeps its settings inside the sandbox
  if [[ "${schemes_dir}" == */.var/app/com.raggesilver.BlackBox/* ]]; then
    settings=(flatpak run --command=gsettings com.raggesilver.BlackBox)
  fi

  prints "Installing Black Box color scheme (${scheme_file})..."

  if ! mkdir -p "${schemes_dir}" || ! {
    echo "{"
    echo "  \"name\": \"${scheme_name}\","
    echo "  \"comment\": \"Auto-generated by Gogh (https://Gogh-Co.github.io/Gogh/)\","
    echo "  \"foreground-color\": \"${FOREGROUND_COLOR}\","
    echo "  \"background-color\": \"${BACKGROUND_COLOR}\","
    echo "  \"palette\": ["
    printf '    "%s",\n' \
      "${COLOR_01}" "${COLOR_02}" "${COLOR_03}" "${COLOR_04}" "${COLOR_05}" \
      "${COLOR_06}" "${COLOR_07}" "${COLOR_08}" "${COLOR_09}" "${COLOR_10}" \
      "${COLOR_11}" "${COLOR_12}" "${COLOR_13}" "${COLOR_14}" "${COLOR_15}"
    echo "    \"${COLOR_16}\""
    echo "  ]"
    echo "}"
  } > "${scheme_file}"; then
    printerr '\n%s\n' "Error: Couldn't write ${scheme_file}."
    exit 1
  fi

  # One scheme per mode; set both, so the theme shows whichever is active
  for key in theme-dark theme-light; do
    if ! "${settings[@]}" set com.raggesilver.BlackBox "${key}" "'${scheme_name}'"; then
      printerr '\n%s\n' "Error: Couldn't select the color scheme. Choose \"${scheme_name}\" in Black Box's preferences after restarting it."
      exit 1
    fi
  done

  recolorTerminal || true

  prints "Done - close every Black Box window and open it again"
  prints "It only loads new color schemes when it starts: until then, new tabs have a black background"
  prints "This tab keeps these colors even if you choose another scheme"
}

# |
# | Applying values on foot
# | ===========================================
# foot 1.26 renamed the [colors] and [colors2] sections to [colors-dark] and
# [colors-light]. 1.28 rejects the old names, and older versions the new ones.
apply_foot() {
  local renamed=1 version colors i color new_config

  version="$(foot --version 2>/dev/null || true)"
  if [[ "${version}" =~ ([0-9]+)\.([0-9]+) ]] &&
     (( BASH_REMATCH[1] == 1 && BASH_REMATCH[2] < 26 )); then
    renamed=0
  fi

  prints "Patching foot configuration file (${CFGFILE}) with new colors..."

  colors="background=${BACKGROUND_COLOR} foreground=${FOREGROUND_COLOR}"
  for i in {0..7}; do
    color="$(printf 'COLOR_%02d' "$((i + 1))")"
    colors+=" regular${i}=${!color}"
  done
  for i in {0..7}; do
    color="$(printf 'COLOR_%02d' "$((i + 9))")"
    colors+=" bright${i}=${!color}"
  done

  if ! new_config="$(mktemp -t gogh.foot.XXXXXX)" ||
     ! updateFootConfig "${CFGFILE}" "${renamed}" "${colors//\#/}" > "${new_config}"; then
    printerr '\n%s\n' "Error: Couldn't read ${CFGFILE}."
    exit 1
  fi

  if ! cmp -s "${CFGFILE}" "${new_config}"; then
    # When applying several themes, only the first one backs up
    if ! { [[ "${LOOP:-1}" -gt 1 ]] || backupConfig "${CFGFILE}"; } ||
       ! cat "${new_config}" > "${CFGFILE}"; then
      rm -f "${new_config}"
      printerr '\n%s\n' "Error: Couldn't update ${CFGFILE}."
      exit 1
    fi
  fi
  rm -f "${new_config}"

  prints "Done - please reopen your foot terminal to see the changes"
}

# |
# | Applying values on Ghostty
# | ===========================================
# Ghostty discovers themes by name from the `themes` directory of its
# configuration directory, so installing a theme file there is all that is
# needed to register it -- it shows up in `ghostty +list-themes` alongside
# the built-in ones and can be used as `theme = <name>`. Lookup is flat, so
# the file has to sit directly in `themes` rather than a subdirectory of it.
#
# Ghostty ships hundreds of themes of its own and 162 of them share a name
# with a Gogh theme. A theme in the configuration directory wins over the
# built-in of the same name, and the theme picker only ever records a name,
# so installing under the bare name would make the built-in unreachable.
# Prefixing keeps both available and groups the Gogh themes in the picker.
apply_ghostty() {
  THEME_DIR="${GHOSTTY_CONFIG_DIRECTORY}/themes"
  THEME_NAME="Gogh ${PROFILE_NAME}"
  THEME_FILE="${THEME_DIR}/${THEME_NAME}"
  INCLUDE_LINE="config-file = ?auto/theme.ghostty"

  prints "Installing Ghostty theme (${THEME_FILE})..."

  mkdir -p "${THEME_DIR}"

  {
    echo "# Color theme: $THEME_NAME"
    echo "# Auto-generated by Gogh (https://Gogh-Co.github.io/Gogh/)"
    echo ""
    echo "palette = 0=$COLOR_01"
    echo "palette = 1=$COLOR_02"
    echo "palette = 2=$COLOR_03"
    echo "palette = 3=$COLOR_04"
    echo "palette = 4=$COLOR_05"
    echo "palette = 5=$COLOR_06"
    echo "palette = 6=$COLOR_07"
    echo "palette = 7=$COLOR_08"
    echo "palette = 8=$COLOR_09"
    echo "palette = 9=$COLOR_10"
    echo "palette = 10=$COLOR_11"
    echo "palette = 11=$COLOR_12"
    echo "palette = 12=$COLOR_13"
    echo "palette = 13=$COLOR_14"
    echo "palette = 14=$COLOR_15"
    echo "palette = 15=$COLOR_16"
    echo ""
    echo "background = $BACKGROUND_COLOR"
    echo "foreground = $FOREGROUND_COLOR"
    echo "cursor-color = $CURSOR_COLOR"

    [[ -n "${HIGHLIGHT_BG_COLOR:-}" ]] && echo "selection-background = $HIGHLIGHT_BG_COLOR"
    [[ -n "${HIGHLIGHT_FG_COLOR:-}" ]] && echo "selection-foreground = $HIGHLIGHT_FG_COLOR"
  } > "${THEME_FILE}"

  # |
  # | Include the theme selected in Ghostty's picker
  # | ===========================================
  # Selecting a theme is left to Ghostty. Its `+list-themes` picker writes the
  # chosen theme to `auto/theme.ghostty`, which Ghostty only reads when the
  # configuration includes it -- so make sure that one line is present, and
  # otherwise leave the user's configuration and their selection alone. The
  # leading `?` marks the include optional, so the configuration stays valid
  # even before anything has been selected.
  if ! grep -qxF "${INCLUDE_LINE}" "${CFGFILE}"; then
    prints "Adding Ghostty's theme include to ${CFGFILE}..."
    {
      echo ""
      echo "# Added by Gogh"
      echo "${INCLUDE_LINE}"
    } >> "${CFGFILE}"
  fi

  prints "Done - \"${THEME_NAME}\" is now registered with Ghostty"
  prints ""
  prints "To use it, either pick it from Ghostty's own theme picker:"
  prints "    ghostty +list-themes        (press w to save your choice, then reload)"
  prints "or set it directly in ${CFGFILE}:"
  prints "    theme = ${THEME_NAME}"
}

# |
# | Applying values on Kitty
# | ===========================================
apply_kitty() {
  prints "Patching kitty configuration file ($CFGFILE) with include of color theme file..."

  COLOR_FILE="colors.conf"

  if ! grep -q "^include $COLOR_FILE$" "$CFGFILE" ; then
    {
      echo ""
      echo "# Added by Gogh"
      echo "include $COLOR_FILE"
    } >> "$CFGFILE"
  fi

  CFGFILE="${KITTY_CONFIG_DIRECTORY}/$COLOR_FILE"

  prints "Updating color theme file ($CFGFILE) with theme..."

  rm -f "$CFGFILE"

  {
    echo "# Color theme: $PROFILE_NAME"
    echo "# Auto-generated by Gogh (https://Gogh-Co.github.io/Gogh/)"
    echo ""
    echo "color0  $COLOR_01"
    echo "color1  $COLOR_02"
    echo "color2  $COLOR_03"
    echo "color3  $COLOR_04"
    echo "color4  $COLOR_05"
    echo "color5  $COLOR_06"
    echo "color6  $COLOR_07"
    echo "color7  $COLOR_08"
    echo "color8  $COLOR_09"
    echo "color9  $COLOR_10"
    echo "color10 $COLOR_11"
    echo "color11 $COLOR_12"
    echo "color12 $COLOR_13"
    echo "color13 $COLOR_14"
    echo "color14 $COLOR_15"
    echo "color15 $COLOR_16"

    echo "background $BACKGROUND_COLOR"
    echo "foreground $FOREGROUND_COLOR"

    [ -n "$HIGHLIGHT_FG_COLOR" ] && echo "selection_foreground $HIGHLIGHT_FG_COLOR"
    [ -n "$HIGHLIGHT_BG_COLOR" ] && echo "selection_background $HIGHLIGHT_BG_COLOR"

    echo "cursor $CURSOR_COLOR"
  } >> "$CFGFILE"

  prints "Done - signaling kitty to reload"
  killall -u "${USER}" -SIGUSR1 kitty || pkill --uid "$(id -u)" -SIGUSR1 kitty || prints "Reload failed. Please reopen your kitty terminal to see the changes."
}

# |
# | Applying values on kmscon
# | ===========================================
apply_kmscon() {
  prints "Patching kmscon configuration file (${CFGFILE}) with new colors..."

  updateKmsconConfig "$CFGFILE" "$COLOR_01"         "palette-black"
  updateKmsconConfig "$CFGFILE" "$COLOR_02"         "palette-red"
  updateKmsconConfig "$CFGFILE" "$COLOR_03"         "palette-green"
  updateKmsconConfig "$CFGFILE" "$COLOR_04"         "palette-yellow"
  updateKmsconConfig "$CFGFILE" "$COLOR_05"         "palette-blue"
  updateKmsconConfig "$CFGFILE" "$COLOR_06"         "palette-magenta"
  updateKmsconConfig "$CFGFILE" "$COLOR_07"         "palette-cyan"
  updateKmsconConfig "$CFGFILE" "$COLOR_08"         "palette-dark-grey"

  updateKmsconConfig "$CFGFILE" "$COLOR_09"         "palette-light-grey"
  updateKmsconConfig "$CFGFILE" "$COLOR_10"         "palette-light-red"
  updateKmsconConfig "$CFGFILE" "$COLOR_11"         "palette-light-green"
  updateKmsconConfig "$CFGFILE" "$COLOR_12"         "palette-light-yellow"
  updateKmsconConfig "$CFGFILE" "$COLOR_13"         "palette-light-blue"
  updateKmsconConfig "$CFGFILE" "$COLOR_14"         "palette-light-magenta"
  updateKmsconConfig "$CFGFILE" "$COLOR_15"         "palette-light-cyan"
  updateKmsconConfig "$CFGFILE" "$COLOR_16"         "palette-white"

  updateKmsconConfig "$CFGFILE" "$BACKGROUND_COLOR" "palette-background"
  updateKmsconConfig "$CFGFILE" "$FOREGROUND_COLOR" "palette-foreground"

  prints "Done - please restart your kmscon vt to see changes"
}

# |
# | Applying values on Konsole
# | ===========================================
apply_konsole() {
  PARENT=$(grep -o "^DefaultProfile=.*$" "${CFGFILE}" | cut -d '=' -f 2)
  if [[ -z "${PARENT}" ]]; then
    PARENT="FALLBACK/"
  fi

  if [[ -z "${XDG_DATA_HOME:-}" ]]; then
    KDIR="${HOME}/.local/share/konsole"
  else
        KDIR="${XDG_DATA_HOME}/konsole"
  fi

  # A fresh system (Konsole never launched, or `~/.local/share/konsole` never
  # created) doesn't have this directory yet -- the `touch` calls below fail
  # silently without it.
  [[ -d "${KDIR}" ]] || mkdir --parents "${KDIR}"

  KPROFILE="${KDIR}/${PROFILE_NAME}.profile"
  if [[ -f "${KPROFILE}" ]]; then
      prints "Profile ${PROFILE_NAME} already exists in Konsole confiuration (${KONSOLE_DIR}); Skipping ..."
      exit 0
  fi

  touch "${KPROFILE}"
  echo -e "[Appearance]\nColorScheme=${PROFILE_NAME}\n" >> "${KPROFILE}"
  echo -e "[General]\nName=${PROFILE_NAME}\nParent=$PARENT" >> "${KPROFILE}"

  KCOLORSCHEME="${KDIR}/${PROFILE_NAME}.colorscheme"
  if [[ -f "${KCOLORSCHEME}" ]]; then
      prints "Color Scheme ${PROFILE_NAME} already exists in Konsole confiuration (${KONSOLE_DIR}); Skipping ..."
      exit 0
  fi

  touch "${KCOLORSCHEME}"
  {
    createKonsoleTriple "Background" "${BACKGROUND_COLOR}" "${BACKGROUND_COLOR}"
    createKonsoleTriple "Color0" "${COLOR_01}" "${COLOR_09}"
    createKonsoleTriple "Color1" "${COLOR_02}" "${COLOR_10}"
    createKonsoleTriple "Color2" "${COLOR_03}" "${COLOR_11}"
    createKonsoleTriple "Color3" "${COLOR_04}" "${COLOR_12}"
    createKonsoleTriple "Color4" "${COLOR_05}" "${COLOR_13}"
    createKonsoleTriple "Color5" "${COLOR_06}" "${COLOR_14}"
    createKonsoleTriple "Color6" "${COLOR_07}" "${COLOR_15}"
    createKonsoleTriple "Color7" "${COLOR_08}" "${COLOR_16}"
    createKonsoleTriple "Foreground" "${FOREGROUND_COLOR}" "${FOREGROUND_COLOR}"
    echo "[General]"
    echo "Blur=false"
    echo "ColorRandomization=false"
    echo "Description=${PROFILE_NAME}"
    echo "Opacity=1"
    echo "Wallpaper="
  } >> "${KCOLORSCHEME}"
}

# |
# | Applying values on iTerm2
# | ===========================================
apply_darwin() {
  BACKGROUND_COLOR=$(convertNameAndRGBtoITerm "Background Color" "$BACKGROUND_COLOR")
  FOREGROUND_COLOR=$(convertNameAndRGBtoITerm "Foreground Color" "$FOREGROUND_COLOR")
  COLOR_01=$(convertNameAndRGBtoITerm "Ansi 0 Color"             "$COLOR_01")
  COLOR_02=$(convertNameAndRGBtoITerm "Ansi 1 Color"             "$COLOR_02")
  COLOR_03=$(convertNameAndRGBtoITerm "Ansi 2 Color"             "$COLOR_03")
  COLOR_04=$(convertNameAndRGBtoITerm "Ansi 3 Color"             "$COLOR_04")
  COLOR_05=$(convertNameAndRGBtoITerm "Ansi 4 Color"             "$COLOR_05")
  COLOR_06=$(convertNameAndRGBtoITerm "Ansi 5 Color"             "$COLOR_06")
  COLOR_07=$(convertNameAndRGBtoITerm "Ansi 6 Color"             "$COLOR_07")
  COLOR_08=$(convertNameAndRGBtoITerm "Ansi 7 Color"             "$COLOR_08")
  COLOR_09=$(convertNameAndRGBtoITerm "Ansi 8 Color"             "$COLOR_09")
  COLOR_10=$(convertNameAndRGBtoITerm "Ansi 9 Color"             "$COLOR_10")
  COLOR_11=$(convertNameAndRGBtoITerm "Ansi 10 Color"            "$COLOR_11")
  COLOR_12=$(convertNameAndRGBtoITerm "Ansi 11 Color"            "$COLOR_12")
  COLOR_13=$(convertNameAndRGBtoITerm "Ansi 12 Color"            "$COLOR_13")
  COLOR_14=$(convertNameAndRGBtoITerm "Ansi 13 Color"            "$COLOR_14")
  COLOR_15=$(convertNameAndRGBtoITerm "Ansi 14 Color"            "$COLOR_15")
  COLOR_16=$(convertNameAndRGBtoITerm "Ansi 15 Color"            "$COLOR_16")

  # Assemble color scheme file contents
  ITERMCOLORS='<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict>'${BACKGROUND_COLOR}${FOREGROUND_COLOR}${COLOR_01}${COLOR_02}${COLOR_03}${COLOR_04}${COLOR_05}${COLOR_06}${COLOR_07}${COLOR_08}${COLOR_09}${COLOR_10}${COLOR_11}${COLOR_12}${COLOR_13}${COLOR_14}${COLOR_15}'</dict></plist>'

  # Dump iTerm color scheme to file and import it by opening it
  echo "${ITERMCOLORS}" > "${PROFILE_NAME}.itermcolors"
  open "${PROFILE_NAME}.itermcolors"
  rm   "${PROFILE_NAME}.itermcolors"
}

# |
# | Applying values on GNOME/MATE/Tilix
# | ===========================================
apply_gtk() {
  local legacy="${1:-}"

  # This is to avoid doing the profile loop definition twice
  if [[ -z "${legacy}" ]]; then
    CONFTOOL="${DCONF} read"
    VISIBLE_NAME="visible-name"
  else
    CONFTOOL="${GCONF} --get"
    VISIBLE_NAME="visible_name"
  fi

  # Check first whether the profile already exists.
  # Word splitting is intentional: the `tr` output is a space-separated
  # list of profile hashes, deliberately split into array elements.
  # shellcheck disable=SC2207
  profile_hashes=($(${CONFTOOL} "${PROFILE_LIST_KEY}" | tr "[]'," " "))
  for profile in "${profile_hashes[@]}"; do
    if [[ "$(${CONFTOOL} "${BASE_DIR}${profile}/${VISIBLE_NAME}" | tr -d "'")" == "${PROFILE_NAME}" ]]; then
      print '%s\n' "Profile already exists" "Skipping..."
      exit 0
    fi
  done

  # Fallback if there is no default profile.
  # Word splitting is intentional: only the first field of the
  # space-separated `tr` output is used, below, as the default slug.
  # shellcheck disable=SC2046
  set -- $(${CONFTOOL} "${PROFILE_LIST_KEY}" | tr "[]'," " ")
  : "${DEFAULT_SLUG:="$1"}"

  : "${PROFILE_NAME:="Default"}"
  : "${PROFILE_SLUG:="Default"}"

  DEFAULT_KEY="${BASE_DIR}${DEFAULT_SLUG:-}"
  PROFILE_KEY="${BASE_DIR}${PROFILE_SLUG:-}"

  if [[ -z "${legacy}" ]]; then
    # Every non-legacy caller (gnome-terminal, mate-terminal, tilix) already
    # validates DEFAULT_SLUG itself before calling `apply_gtk`, via the same
    # `gsettings` fallback -- so check that directly instead of re-deriving
    # "any profile exists" from `dconf list "${BASE_DIR%:}"`. That path-based
    # check happened to keep working for gnome-terminal/tilix only because
    # their PROFILE_LIST_KEY is a direct child of BASE_DIR (seeding the list
    # incidentally populates it); MATE's PROFILE_LIST_KEY lives under a
    # sibling `.../global/` subtree instead, so the same fresh-install case
    # that DEFAULT_SLUG's fallback already resolved still failed this
    # second, redundant check.
    if [[ -z "${DEFAULT_SLUG}" ]]; then
      # Provide a user-friendly error if no saved profile exists, otherwise
      # it will display "Error gconftool not found!". This can happen on a
      # newly installed system (happened on CentOS 7).
      printserr "Error, no saved profiles found!" \
      "Possible fix, new a profile (Terminal > Edit > Preferences > Profiles > New, then Close) and try again." \
      "You can safely delete the created profile after the installation."
      exit 1
    fi

    BACKGROUND_COLOR=$(gnome_color   "$BACKGROUND_COLOR")
    FOREGROUND_COLOR=$(gnome_color   "$FOREGROUND_COLOR")
    CURSOR_COLOR=$(gnome_color       "$CURSOR_COLOR")
    HIGHLIGHT_BG_COLOR=$(gnome_color "$HIGHLIGHT_BG_COLOR")
    HIGHLIGHT_FG_COLOR=$(gnome_color "$HIGHLIGHT_FG_COLOR")
    COLOR_01=$(gnome_color           "$COLOR_01")
    COLOR_02=$(gnome_color           "$COLOR_02")
    COLOR_03=$(gnome_color           "$COLOR_03")
    COLOR_04=$(gnome_color           "$COLOR_04")
    COLOR_05=$(gnome_color           "$COLOR_05")
    COLOR_06=$(gnome_color           "$COLOR_06")
    COLOR_07=$(gnome_color           "$COLOR_07")
    COLOR_08=$(gnome_color           "$COLOR_08")
    COLOR_09=$(gnome_color           "$COLOR_09")
    COLOR_10=$(gnome_color           "$COLOR_10")
    COLOR_11=$(gnome_color           "$COLOR_11")
    COLOR_12=$(gnome_color           "$COLOR_12")
    COLOR_13=$(gnome_color           "$COLOR_13")
    COLOR_14=$(gnome_color           "$COLOR_14")
    COLOR_15=$(gnome_color           "$COLOR_15")
    COLOR_16=$(gnome_color           "$COLOR_16")

    # Copy existing settings from the default profile
    $DCONF dump               "${DEFAULT_KEY}/" | $DCONF load "${PROFILE_KEY}/"

    # Add the new copy to the global list of profiles
    dlist_append              "${PROFILE_LIST_KEY}" "${PROFILE_SLUG#:}"

    set_theme
    dset palette              "${LEFT_WRAPPER:-}'${COLOR_01}${PALETTE_DELIM}${COLOR_02}${PALETTE_DELIM}${COLOR_03}${PALETTE_DELIM}${COLOR_04}${PALETTE_DELIM}${COLOR_05}${PALETTE_DELIM}${COLOR_06}${PALETTE_DELIM}${COLOR_07}${PALETTE_DELIM}${COLOR_08}${PALETTE_DELIM}${COLOR_09}${PALETTE_DELIM}${COLOR_10}${PALETTE_DELIM}${COLOR_11}${PALETTE_DELIM}${COLOR_12}${PALETTE_DELIM}${COLOR_13}${PALETTE_DELIM}${COLOR_14}${PALETTE_DELIM}${COLOR_15}${PALETTE_DELIM}${COLOR_16}'${RIGHT_WRAPPER:-}"
    # MATE
    ${LEGACY_BOLD:-} && dset allow-bold "true"
  else
    # Append the Base16 profile to the profile list
    glist_append string       "${PROFILE_LIST_KEY}" "${PROFILE_SLUG}"

    legacy_set_theme
    gcset string palette      "${COLOR_01}:${COLOR_02}:${COLOR_03}:${COLOR_04}:${COLOR_05}:${COLOR_06}:${COLOR_07}:${COLOR_08}:${COLOR_09}:${COLOR_10}:${COLOR_11}:${COLOR_12}:${COLOR_13}:${COLOR_14}:${COLOR_15}:${COLOR_16}"
    ${LEGACY_BOLD:-} && gcset bool allow-bold "true"
  fi
}

# |
# | Applying values on Guake
# | ===========================================
apply_guake() {
  local legacy="${1:-}"

  if [[ -z "${legacy}" ]]; then
    if ${GS} list-children guake &>/dev/null; then
      PROFILE_KEY="guake.style.font"
      gset palette              "'${COLOR_01}:${COLOR_02}:${COLOR_03}:${COLOR_04}:${COLOR_05}:${COLOR_06}:${COLOR_07}:${COLOR_08}:${COLOR_09}:${COLOR_10}:${COLOR_11}:${COLOR_12}:${COLOR_13}:${COLOR_14}:${COLOR_15}:${COLOR_16}:${FOREGROUND_COLOR}:${BACKGROUND_COLOR}'"
      gset palette-name         "'${PROFILE_NAME}'"
      gset allow-bold 'true'
    else
      PROFILE_KEY="/apps/guake/style/font"
      dset palette              "'${COLOR_01}:${COLOR_02}:${COLOR_03}:${COLOR_04}:${COLOR_05}:${COLOR_06}:${COLOR_07}:${COLOR_08}:${COLOR_09}:${COLOR_10}:${COLOR_11}:${COLOR_12}:${COLOR_13}:${COLOR_14}:${COLOR_15}:${COLOR_16}:${FOREGROUND_COLOR}:${BACKGROUND_COLOR}'"
      dset palette-name         "'${PROFILE_NAME}'"
      dset allow-bold 'true'
    fi
  else
    gcset string color        "${FOREGROUND_COLOR}"
    gcset string palette      "${COLOR_01}:${COLOR_02}:${COLOR_03}:${COLOR_04}:${COLOR_05}:${COLOR_06}:${COLOR_07}:${COLOR_08}:${COLOR_09}:${COLOR_10}:${COLOR_11}:${COLOR_12}:${COLOR_13}:${COLOR_14}:${COLOR_15}:${COLOR_16}"
    gcset string palette-name "${PROFILE_NAME}"
    PROFILE_KEY="/apps/guake/style/background"
    gcset string color        "${BACKGROUND_COLOR}"

  fi
}

# |
# | Applying values on Tilix color schemes
# | ===========================================
apply_tilixschemes() {
  if [[ ${TILIX_RES::1} =~ ^(y|Y)$ ]]; then
    [[ -d "${HOME}/.config/tilix/schemes" ]] || mkdir -p "${HOME}/.config/tilix/schemes"

    TILIXCOLORS='{\n\t"name": "'${PROFILE_NAME}'",\n\t"comment": "Generated by Gogh",\n\t"foreground-color": "'${FOREGROUND_COLOR}'",\n\t"background-color":"'${BACKGROUND_COLOR}'",\n\t"cursor-background-color": "'${CURSOR_COLOR}'",\n\t"palette": [\n\t\t"'${COLOR_01}'",\n\t\t"'${COLOR_02}'",\n\t\t"'${COLOR_03}'",\n\t\t"'${COLOR_04}'",\n\t\t"'${COLOR_05}'",\n\t\t"'${COLOR_06}'",\n\t\t"'${COLOR_07}'",\n\t\t"'${COLOR_08}'",\n\t\t"'${COLOR_09}'",\n\t\t"'${COLOR_10}'",\n\t\t"'${COLOR_11}'",\n\t\t"'${COLOR_12}'",\n\t\t"'${COLOR_13}'",\n\t\t"'${COLOR_14}'",\n\t\t"'${COLOR_15}'",\n\t\t"'${COLOR_16}'"\n\t],\n\t"use-badge-color": false,\n\t"use-bold-color": false,\n\t"use-cursor-color": false,\n\t"use-highlight-color": false,\n\t"use-theme-colors": false\n}'
    # `scratchdir` is exported by `gogh.sh` when TILIX_RES matches y/Y -- a
    # cross-script contract shellcheck can't see analyzing this file alone.
    # shellcheck disable=SC2154
    echo -e "${TILIXCOLORS}" > "${scratchdir}/${PROFILE_NAME}.json"

    # Note: Tilix does not store the color scheme name in `dconf`, so we have
    # to update the color palette of the current profile to switch to the new
    # theme, but only on the last loop to avoid a flashing terminal.
    if ((LOOP == OPTLENGTH)); then
      cp -f "${scratchdir}"/* "$HOME/.config/tilix/schemes/"
      rm -rf "${scratchdir}"
      if [ -z "${GOGH_NONINTERACTIVE+no}" ] && [ -z "${GOGH_USE_NEW_THEME+no}" ]; then
              read -r -p "All done - apply new theme? [y/N] " -n 1 TILIX_RES
      elif [ -n "${GOGH_USE_NEW_THEME+yes}" ]; then
              TILIX_RES="Y"
      else
              TILIX_RES="N"
      fi
      if [[ ${TILIX_RES::1} =~ ^(y|Y)$ ]]; then
        PROFILE_KEY="${BASE_DIR}${DEFAULT_SLUG}"
        PROFILE_NAME="$(${DCONF} read "${PROFILE_KEY}/visible-name" | tr -d \')"
        # Same schema-default gap as the profile list/default above, just for
        # this one profile's display name.
        if [[ -z "${PROFILE_NAME}" ]] && [[ -n "${GS}" ]]; then
          PROFILE_NAME="$(${GS} get "com.gexperts.Tilix.Profile:${PROFILE_KEY}/" visible-name | tr -d \')"
        fi
        set_theme
        dset palette "['${COLOR_01}', '${COLOR_02}', '${COLOR_03}', '${COLOR_04}', '${COLOR_05}', '${COLOR_06}', '${COLOR_07}', '${COLOR_08}', '${COLOR_09}', '${COLOR_10}', '${COLOR_11}', '${COLOR_12}', '${COLOR_13}', '${COLOR_14}', '${COLOR_15}', '${COLOR_16}']"
      fi
    fi

    unset PROFILE_NAME
    unset PROFILE_SLUG
    unset TILIXCOLORS
    exit 0
  fi
}

# |
# | Applying values on Xfce Terminal
# | ===========================================
apply_xfce4-terminal() {
    # Xfce Terminal has no profiles, instead it uses color presets
    SCHEMEDIR="${HOME}/.local/share/xfce4/terminal/colorschemes"
    CONFFILE="${HOME}/.config/xfce4/terminal/terminalrc"

    if [[ ! (-w "${CONFFILE}") ]]; then
      if [[ -r "${XDG_CONFIG_DIRS%%:*}/Terminal/terminalrc" ]]; then
        cp "${XDG_CONFIG_DIRS%%:*}/Terminal/terminalrc" "${CONFFILE}"
      else
        [[ -d "$(dirname "${CONFFILE}")" ]] || mkdir --parents "$(dirname "${CONFFILE}")"
        touch "${CONFFILE}" || { printserr "Error: xfce4-terminal config file not writeable: ${CONFFILE}"; exit 1; }
      fi
    fi

    [[ -d "${SCHEMEDIR}" ]] || mkdir -p "${SCHEMEDIR}"

    F_NAME=${PROFILE_NAME// /-}
    F_NAME=$(echo "${F_NAME}" | tr -d ":()")
    F_NAME=$(echo "${F_NAME}" | awk '{print tolower($0)}')

    FF_NAME="${SCHEMEDIR}/${F_NAME}.theme"

    touch "${FF_NAME}"

    L_COLORCURSOR="ColorCursor=${CURSOR_COLOR}"
    L_COLORPALETTE="ColorPalette=${COLOR_01};${COLOR_02};${COLOR_03};${COLOR_04};${COLOR_05};${COLOR_06};${COLOR_07};${COLOR_08};${COLOR_09};${COLOR_10};${COLOR_11};${COLOR_12};${COLOR_13};${COLOR_14};${COLOR_15};${COLOR_16}"

    printf '%s\n' \
        "; Generated by Gogh" \
        "; https://Gogh-Co.github.io/Gogh" \
        "[Scheme]" \
        "Name=${PROFILE_NAME}" \
        "ColorForeground=${FOREGROUND_COLOR}" \
        "ColorBackground=${BACKGROUND_COLOR}" \
        "${L_COLORCURSOR}" \
        "${L_COLORPALETTE}" \
        "ColorCursorUseDefault=FALSE" > "${FF_NAME}"

    # Apply the last theme in the queue. xfce4-terminal monitors its rc file
    # and doesn't reference any of the themes in there, so the color settings
    # need to be written there directly.
    if ((LOOP == OPTLENGTH)); then
        if [ -z "${GOGH_NONINTERACTIVE+no}" ] && [ -z "${GOGH_USE_NEW_THEME+no}" ]; then
            read -r -p "All done - apply new theme? [y/N] " -n 1 XFCE4_APPLY_CURR_THEME
        elif [ -n "${GOGH_USE_NEW_THEME+yes}" ]; then
            XFCE4_APPLY_CURR_THEME="Y"
        else
            XFCE4_APPLY_CURR_THEME="N"
        fi
        if [[ ${XFCE4_APPLY_CURR_THEME::1} =~ ^(y|Y)$ ]]; then
            if grep -q "^ColorPalette=" "${CONFFILE}"; then
                sed -i -r -e "s/^ColorPalette=.*/${L_COLORPALETTE}/" "${CONFFILE}"
            else
                echo "${L_COLORPALETTE}" >> "${CONFFILE}"
            fi

            if grep -q "^ColorCursor=" "${CONFFILE}"; then
                sed -i -r -e "s/^ColorCursor=.*/${L_COLORCURSOR}/" "${CONFFILE}"
            else
                echo "${L_COLORCURSOR}" >> "${CONFFILE}"
            fi

            if grep -q "^ColorForeground=" "${CONFFILE}"; then
                sed -i -r -e "s/^ColorForeground=.*/ColorForeground=${FOREGROUND_COLOR}/" "${CONFFILE}"
            else
                echo "ColorForeground=${FOREGROUND_COLOR}" >> "${CONFFILE}"
            fi

            if grep -q "^ColorBackground=" "${CONFFILE}"; then
                sed -i -r -e "s/^ColorBackground=.*/ColorBackground=${BACKGROUND_COLOR}/" "${CONFFILE}"
            else
                echo "ColorBackground=${BACKGROUND_COLOR}" >> "${CONFFILE}"
            fi

            if grep -q "^ColorCursorUseDefault=FALSE" "${CONFFILE}"; then
                true
            else
                echo "ColorCursorUseDefault=FALSE" >> "${CONFFILE}"
            fi
        fi
    fi

    unset SCHEMEDIR
    unset CONFFILE
    unset PROFILE_NAME
    unset F_NAME
    unset FF_NAME
    unset L_COLORCURSOR
    unset L_COLORPALETTE
    exit 0
}

# |
# | Applying values on the Linux virtual console
# | ===========================================
apply_linux_vt () {
  local theme_dir
  if [[ "${USER}" = "root" ]]; then
    theme_dir=/usr/local/share/vtrgb-gogh
  else
    theme_dir=~/.vtrgb-gogh
  fi
  mkdir -p "${theme_dir}"

  local file_name="${theme_dir}"/"${PROFILE_NAME}"
  if [[ ! -f "${file_name}" ]]; then
    touch "${file_name}"
          for c in $(seq -s " " -w 16); do
            local color=COLOR_${c}
            echo "${!color}" >> "${file_name}"
          done
    # Apply the theme if `setvtrgb` exists
    if command -v setvtrgb >/dev/null 2>&1; then
            setvtrgb "${file_name}"
            echo setvtrgb "${file_name}"
            # Preview
            gogh_colors
    fi
  fi

  if command -v update-alternatives >/dev/null 2>&1 && [[ "${USER}" = "root" ]]; then
    update-alternatives --install /etc/vtrgb vtrgb "${file_name}" 30
    update-alternatives --set vtrgb "${file_name}"
    setvtrgb /etc/vtrgb
  fi
}

# |
# | Applying values on Termux
# | ===========================================
apply_termux() {

  updateTermuxConfig "$CFGFILE" "$BACKGROUND_COLOR" "background"
  updateTermuxConfig "$CFGFILE" "$FOREGROUND_COLOR" "foreground"

  updateTermuxConfig "$CFGFILE" "$CURSOR_COLOR" "cursor"
  
  updateTermuxConfig "$CFGFILE" "$COLOR_01"         "color0"
  updateTermuxConfig "$CFGFILE" "$COLOR_02"         "color1"
  updateTermuxConfig "$CFGFILE" "$COLOR_03"         "color2"
  updateTermuxConfig "$CFGFILE" "$COLOR_04"         "color3"
  updateTermuxConfig "$CFGFILE" "$COLOR_05"         "color4"
  updateTermuxConfig "$CFGFILE" "$COLOR_06"         "color5"
  updateTermuxConfig "$CFGFILE" "$COLOR_07"         "color6"
  updateTermuxConfig "$CFGFILE" "$COLOR_08"         "color7"
  updateTermuxConfig "$CFGFILE" "$COLOR_09"         "color8"

  updateTermuxConfig "$CFGFILE" "$COLOR_10"         "color9"
  updateTermuxConfig "$CFGFILE" "$COLOR_11"         "color10"
  updateTermuxConfig "$CFGFILE" "$COLOR_12"         "color11"
  updateTermuxConfig "$CFGFILE" "$COLOR_13"         "color12"
  updateTermuxConfig "$CFGFILE" "$COLOR_14"         "color13"
  updateTermuxConfig "$CFGFILE" "$COLOR_15"         "color14"
  updateTermuxConfig "$CFGFILE" "$COLOR_16"         "color15"

  local res
  if [[ -z "${GOGH_NONINTERACTIVE+no}" ]] && [[ -z "${GOGH_USE_NEW_THEME+no}" ]]; then
    read -r -p "All done - apply new theme? [y/N] " -n 1
    res="${REPLY}"
    unset REPLY
  elif [[ -n "${GOGH_USE_NEW_THEME+yes}" ]]; then
    res="Y"
  else
    res="N"
  fi

  if [[ "${res}" =~ ^(y|Y) ]]; then
    termux-reload-settings || true
  fi
}

# |
# | Applying values on WezTerm using dynamic color escape sequences
# | ===========================================
# Print the escape sequences that recolor the terminal reading them
printColorSequences () {
  # Build the color palette escape sequence
  # Format: \033]4;0;color0;1;color1;...;15;color15\007
  local palette_seq="\\033]4"
  palette_seq="${palette_seq};0;${COLOR_01}"
  palette_seq="${palette_seq};1;${COLOR_02}"
  palette_seq="${palette_seq};2;${COLOR_03}"
  palette_seq="${palette_seq};3;${COLOR_04}"
  palette_seq="${palette_seq};4;${COLOR_05}"
  palette_seq="${palette_seq};5;${COLOR_06}"
  palette_seq="${palette_seq};6;${COLOR_07}"
  palette_seq="${palette_seq};7;${COLOR_08}"
  palette_seq="${palette_seq};8;${COLOR_09}"
  palette_seq="${palette_seq};9;${COLOR_10}"
  palette_seq="${palette_seq};10;${COLOR_11}"
  palette_seq="${palette_seq};11;${COLOR_12}"
  palette_seq="${palette_seq};12;${COLOR_13}"
  palette_seq="${palette_seq};13;${COLOR_14}"
  palette_seq="${palette_seq};14;${COLOR_15}"
  palette_seq="${palette_seq};15;${COLOR_16}\\007"

  # Apply the color palette.
  # The literal \033/\007 sequences in `palette_seq` need `printf`'s own
  # format-string escape processing to become real ESC/BEL bytes --
  # `printf '%s'` would print them as literal backslash-digit text instead
  # (verified). The dynamic parts (COLOR_01..COLOR_16) are hex colors
  # validated by `tools/validate/validate_colors.py`, never containing "%",
  # so there's no real risk from using it as the format.
  # shellcheck disable=SC2059
  printf "${palette_seq}"

  # Set foreground color (escape sequence 10)
  printf '\033]10;%s\007' "${FOREGROUND_COLOR}"

  # Set background color (escape sequence 11)
  printf '\033]11;%s\007' "${BACKGROUND_COLOR}"

  # Set cursor color (escape sequence 12)
  printf '\033]12;%s\007' "${CURSOR_COLOR}"
}

# Straight to the terminal: installs/*.sh discard stdout when
# GOGH_NONINTERACTIVE is set. Fails when there's no terminal to recolor.
recolorTerminal () {
  { printColorSequences > /dev/tty; } 2>/dev/null
}

apply_wezterm() {
  prints "Applying Wezterm color theme using dynamic color escape sequences..."

  if ! recolorTerminal; then
    printerr '\n%s\n' "Error: There's no terminal to recolor. Run Gogh inside Wezterm."
    exit 1
  fi

  prints "Done - Wezterm colors have been applied dynamically."
  prints "Theme: ${PROFILE_NAME}"
}

# |
# | Applying values on the VS Code integrated terminal
# | ===========================================
# The colors live in the user's settings.json, which can have comments, and
# with a remote window is on another machine, so it isn't edited. The open
# terminal is recolored, and the setting that makes it permanent is printed.
apply_vscode() {
  local names=(Black Red Green Yellow Blue Magenta Cyan White) color i

  if recolorTerminal; then
    prints "Done - this terminal has the theme until you close it"
    prints ""
  elif [[ -n "${GOGH_NONINTERACTIVE+yes}" ]]; then
    # The settings below aren't printed either, so nothing would be left
    printerr '\n%s\n' "Error: There's no terminal to recolor. Run Gogh inside VS Code's terminal."
    exit 1
  fi
  prints "To use it in every VS Code terminal, run \"Preferences: Open User Settings (JSON)\" from the"
  prints "Command Palette and paste this right after the first {. If workbench.colorCustomizations is"
  prints "already there, paste only the inner lines, right after its {, and delete its old terminal colors:"
  prints ""
  prints "\"workbench.colorCustomizations\": {"
  for i in {0..7}; do
    color="$(printf 'COLOR_%02d' "$((i + 1))")"
    prints "  \"terminal.ansi${names[i]}\": \"${!color}\","
    color="$(printf 'COLOR_%02d' "$((i + 9))")"
    prints "  \"terminal.ansiBright${names[i]}\": \"${!color}\","
  done
  prints "  \"terminal.background\": \"${BACKGROUND_COLOR}\","
  prints "  \"terminal.foreground\": \"${FOREGROUND_COLOR}\","
  # The last comma too, for pasting before other lines; VS Code accepts it
  prints "  \"terminalCursor.foreground\": \"${CURSOR_COLOR}\","
  prints "},"
}

# |
# | Applying values on Windows Terminal
# | ===========================================
# Print the user's local application data directory on Windows as a path this
# shell can use, from WSL or from Git Bash, MSYS2 or Cygwin
windowsLocalAppData () {
  local dir cmd

  if command -v cygpath > /dev/null; then
    dir="$(cygpath -u "${LOCALAPPDATA:-}")"
  else
    # The Windows directories can be left out of PATH in wsl.conf
    cmd="$(command -v cmd.exe || echo /mnt/c/Windows/System32/cmd.exe)"
    # `/u` prints UTF-16, or user names with accents would come out garbled.
    # `/d` skips the user's AutoRun commands, which could print something else.
    dir="$("${cmd}" /d /u /c 'echo %LOCALAPPDATA%' 2>/dev/null < /dev/null | iconv -f UTF-16LE -t UTF-8 | tr -d '\r' | tail -n 1)"
    dir="$(wslpath -u "${dir}" 2>/dev/null)"
  fi

  [[ -n "${dir}" && -d "${dir}" ]] && printf '%s' "${dir}"
}

# Windows Terminal merges the JSON "fragments" that applications leave in their
# own directory into the user's settings, so settings.json isn't edited. One
# file adds the color scheme, and another one per profile selects it.
# https://learn.microsoft.com/windows/terminal/json-fragment-extensions
apply_windows_terminal() {
  local names=(black red green yellow blue purple cyan white)
  local bright_names=(brightBlack brightRed brightGreen brightYellow brightBlue brightPurple brightCyan brightWhite)
  local fragments_dir scheme_name color i

  if ! fragments_dir="$(windowsLocalAppData)"; then
    printerr '\n%s\n' "Error: Couldn't find the Windows local application data directory (%LOCALAPPDATA%)."
    exit 1
  fi
  fragments_dir="${fragments_dir}/Microsoft/Windows Terminal/Fragments/Gogh"
  scheme_name="Gogh ${PROFILE_NAME}"

  prints "Installing Windows Terminal color scheme (${fragments_dir})..."

  if ! mkdir -p "${fragments_dir}" || ! {
    echo "{"
    echo "  \"schemes\": ["
    echo "    {"
    echo "      \"name\": \"${scheme_name}\","
    for i in {0..7}; do
      color="$(printf 'COLOR_%02d' "$((i + 1))")"
      echo "      \"${names[i]}\": \"${!color}\","
      color="$(printf 'COLOR_%02d' "$((i + 9))")"
      echo "      \"${bright_names[i]}\": \"${!color}\","
    done
    echo "      \"background\": \"${BACKGROUND_COLOR}\","
    echo "      \"foreground\": \"${FOREGROUND_COLOR}\","
    echo "      \"cursorColor\": \"${CURSOR_COLOR}\""
    echo "    }"
    echo "  ]"
    echo "}"
  } > "${fragments_dir}/${scheme_name}.json"; then
    printerr '\n%s\n' "Error: Couldn't write to ${fragments_dir}."
    exit 1
  fi

  # The profile this shell runs in, as {GUID}
  if [[ "${WT_PROFILE_ID:-}" =~ ^\{([[:xdigit:]-]{36})\}$ ]]; then
    if ! printf '{\n  "profiles": [\n    { "updates": "%s", "colorScheme": "%s" }\n  ]\n}\n' \
         "${WT_PROFILE_ID}" "${scheme_name}" > "${fragments_dir}/profile-${BASH_REMATCH[1]}.json"; then
      printerr '\n%s\n' "Error: Couldn't write to ${fragments_dir}."
      exit 1
    fi
  fi

  recolorTerminal || true

  prints "Done - close every Windows Terminal window and open it again"
  prints "If this profile still has other colors, choose \"${scheme_name}\" in its Appearance settings"
}

# |
# | Applying values on xterm
# | ===========================================
# xterm reads its X resources from ~/XTerm by itself (~/UXTerm when started as
# uxterm), unlike ~/.Xresources, which only works once something loads it with
# `xrdb`. The theme goes into its own file, so the user's resources only get
# one include line. Open windows don't reload resources: the current one is
# recolored with escape sequences.
apply_xterm() {
  local theme_file include class config color i separator

  theme_file="${XDG_CONFIG_HOME:-${HOME}/.config}/gogh/xterm.ad"
  include="#include \"${theme_file}\""

  prints "Writing xterm color theme file (${theme_file})..."

  if ! mkdir -p "$(dirname "${theme_file}")" || ! {
    echo "! Color theme: ${PROFILE_NAME}"
    echo "! Auto-generated by Gogh (https://Gogh-Co.github.io/Gogh/)"
    for class in XTerm UXTerm; do
      echo ""
      echo "${class}*VT100*background: ${BACKGROUND_COLOR}"
      echo "${class}*VT100*foreground: ${FOREGROUND_COLOR}"
      echo "${class}*VT100*cursorColor: ${CURSOR_COLOR}"
      for i in {0..15}; do
        color="$(printf 'COLOR_%02d' "$((i + 1))")"
        echo "${class}*VT100*color${i}: ${!color}"
      done
    done
  } > "${theme_file}"; then
    printerr '\n%s\n' "Error: Couldn't write ${theme_file}."
    exit 1
  fi

  for config in "${HOME}/XTerm" "${HOME}/UXTerm"; do
    grep -qsxF "${include}" "${config}" && continue
    # Don't glue the include to a last line that has no newline
    separator=""
    [[ -z "$(tail -c 1 "${config}" 2>/dev/null)" ]] || separator=$'\n'
    if ! printf '%s! Added by Gogh\n%s\n' "${separator}" "${include}" >> "${config}"; then
      printerr '\n%s\n' "Error: Couldn't update ${config}."
      exit 1
    fi
    prints "Updated ${config} to include the theme"
  done

  recolorTerminal || true

  prints "Done - new xterm windows will use the theme too"
}

# |
# | Applying values on Zellij
# | ===========================================
# Print a component of a Zellij theme:
#   zellijThemeComponent <name> <base> <background> <emphasis 0-3>
zellijThemeComponent () {
  echo "        ${1} {"
  echo "            base \"${2}\""
  echo "            background \"${3}\""
  echo "            emphasis_0 \"${4}\""
  echo "            emphasis_1 \"${5}\""
  echo "            emphasis_2 \"${6}\""
  echo "            emphasis_3 \"${7}\""
  echo "        }"
}

# Zellij loads every file in the `themes` directory of its configuration
# directory, so writing one there is enough to register the theme. As with
# Ghostty, it's prefixed to keep Zellij's own themes reachable, and selecting
# it is left to the user.
#
# The components color Zellij's interface. `terminal_colors` is the palette
# of the Zellij terminal window; inside another terminal, that terminal's own
# colors are used.
apply_zellij() {
  local theme_dir theme_name theme_file selection_color
  local bg_r bg_g bg_b fg_r fg_g fg_b
  local bg="${BACKGROUND_COLOR}" fg="${FOREGROUND_COLOR}"

  theme_dir="${ZELLIJ_CONFIG_DIR}/themes"
  theme_name="Gogh ${PROFILE_NAME}"
  theme_file="${theme_dir}/${theme_name}.kdl"

  # A quarter of the way from the background to the foreground, so selected
  # text stays readable on both dark and light themes
  read -r bg_r bg_g bg_b <<< "$(hexRGBtoDecRGB "${bg}")"
  read -r fg_r fg_g fg_b <<< "$(hexRGBtoDecRGB "${fg}")"
  selection_color="$(printf '#%02X%02X%02X' \
    "$(( (bg_r * 3 + fg_r) / 4 ))" "$(( (bg_g * 3 + fg_g) / 4 ))" "$(( (bg_b * 3 + fg_b) / 4 ))")"

  prints "Installing Zellij theme (${theme_file})..."

  if ! mkdir -p "${theme_dir}" || ! {
    echo "// Color theme: ${PROFILE_NAME}"
    echo "// Auto-generated by Gogh (https://Gogh-Co.github.io/Gogh/)"
    echo "themes {"
    echo "    \"${theme_name}\" {"
    zellijThemeComponent "text_unselected"       "${fg}" "${bg}" "${COLOR_04}" "${COLOR_07}" "${COLOR_03}" "${COLOR_06}"
    zellijThemeComponent "text_selected"         "${fg}" "${selection_color}" "${COLOR_04}" "${COLOR_07}" "${COLOR_03}" "${COLOR_06}"
    zellijThemeComponent "ribbon_unselected"     "${bg}" "${fg}" "${COLOR_02}" "${COLOR_05}" "${COLOR_06}" "${COLOR_03}"
    zellijThemeComponent "ribbon_selected"       "${bg}" "${COLOR_03}" "${COLOR_02}" "${COLOR_05}" "${COLOR_06}" "${COLOR_01}"
    zellijThemeComponent "table_title"           "${COLOR_03}" "${bg}" "${COLOR_04}" "${COLOR_07}" "${COLOR_03}" "${COLOR_06}"
    zellijThemeComponent "table_cell_unselected" "${fg}" "${bg}" "${COLOR_04}" "${COLOR_07}" "${COLOR_03}" "${COLOR_06}"
    zellijThemeComponent "table_cell_selected"   "${fg}" "${selection_color}" "${COLOR_04}" "${COLOR_07}" "${COLOR_03}" "${COLOR_06}"
    zellijThemeComponent "list_unselected"       "${fg}" "${bg}" "${COLOR_04}" "${COLOR_07}" "${COLOR_03}" "${COLOR_06}"
    zellijThemeComponent "list_selected"         "${fg}" "${selection_color}" "${COLOR_04}" "${COLOR_07}" "${COLOR_03}" "${COLOR_06}"
    zellijThemeComponent "frame_selected"        "${COLOR_03}" "${bg}" "${COLOR_04}" "${COLOR_07}" "${COLOR_06}" "${COLOR_05}"
    zellijThemeComponent "frame_highlight"       "${COLOR_04}" "${bg}" "${COLOR_06}" "${COLOR_07}" "${COLOR_03}" "${COLOR_05}"
    zellijThemeComponent "exit_code_success"     "${COLOR_03}" "${bg}" "${COLOR_07}" "${COLOR_04}" "${COLOR_06}" "${COLOR_05}"
    zellijThemeComponent "exit_code_error"       "${COLOR_02}" "${bg}" "${COLOR_04}" "${COLOR_07}" "${COLOR_06}" "${COLOR_05}"
    echo "        terminal_colors {"
    echo "            black \"${COLOR_01}\""
    echo "            red \"${COLOR_02}\""
    echo "            green \"${COLOR_03}\""
    echo "            yellow \"${COLOR_04}\""
    echo "            blue \"${COLOR_05}\""
    echo "            magenta \"${COLOR_06}\""
    echo "            cyan \"${COLOR_07}\""
    echo "            white \"${COLOR_08}\""
    echo "            bright_black \"${COLOR_09}\""
    echo "            bright_red \"${COLOR_10}\""
    echo "            bright_green \"${COLOR_11}\""
    echo "            bright_yellow \"${COLOR_12}\""
    echo "            bright_blue \"${COLOR_13}\""
    echo "            bright_magenta \"${COLOR_14}\""
    echo "            bright_cyan \"${COLOR_15}\""
    echo "            bright_white \"${COLOR_16}\""
    echo "        }"
    echo "    }"
    echo "}"
  } > "${theme_file}"; then
    printerr '\n%s\n' "Error: Couldn't write ${theme_file}."
    exit 1
  fi

  prints "Done - \"${theme_name}\" is now available in Zellij"
  prints ""
  prints "To use it, set it in ${CFGFILE}:"
  prints "    theme \"${theme_name}\""
}


# | ===========================================
# | MAIN
# | ===========================================

# |
# | Apply the theme on the detected terminal
# | ===========================================
[[ -n "${UUIDGEN}" ]] && PROFILE_SLUG="$(uuidgen)"

case "${TERMINAL}" in
  pantheon-terminal|io.elementary.t* )
    if [[ "${TERMINAL}" == "pantheon-terminal" ]]; then
      PROFILE_KEY="org.pantheon.terminal.settings"
    else
      PROFILE_KEY="io.elementary.terminal.settings"
    fi
    apply_elementary
    ;;

  iTerm.app )
    apply_darwin
    ;;

  mintty )
    apply_cygwin
    ;;

  guake )
    if ${GS} list-children guake &>/dev/null || [[ -n "$(${DCONF} list /apps/guake/style/)" ]]; then
      apply_guake
    else
      apply_guake legacy
    fi
    ;;

  gnome-terminal* )
    # Modern GNOME Terminal is detected by schema presence, not by `dconf`
    # having written keys -- `dconf list` is empty for a never-customized
    # default profile even on a fully modern install, which used to misroute
    # here into the legacy `gconftool-2` branch below.
    if [[ -n "$(${DCONF} list /org/gnome/terminal/)" ]] || { [[ -n "${GS}" ]] && ${GS} list-schemas 2>/dev/null | grep -qx "org.gnome.Terminal.ProfilesList"; }; then
      BASE_DIR="/org/gnome/terminal/legacy/profiles:/:"
      PROFILE_LIST_KEY="${BASE_DIR%:}list"

      # Note: `${BASE_DIR%s}` is a workaround to avoid additional conditional
      # testing for existing profiles if the terminal is gnome-terminal.
      : "${DEFAULT_SLUG:="$(${DCONF} read "${BASE_DIR%:}default" | tr -d \')"}"

      # GNOME Terminal ships the default profile as a schema default, and
      # `dconf` only reports values the user has set, so this reads back empty
      # until a profile is added or renamed. `gsettings` does honour schema
      # defaults.
      if [[ -z "${DEFAULT_SLUG}" ]] && [[ -n "${GS}" ]]; then
        DEFAULT_SLUG="$(${GS} get org.gnome.Terminal.ProfilesList default | tr -d \')"
      fi
      seed_profile_list_from_gsettings "${PROFILE_LIST_KEY}" "org.gnome.Terminal.ProfilesList" "list"

      if [[ -z "${DEFAULT_SLUG}" ]]; then
        printserr "Error, no saved profiles found!" \
        "Possible fix, create a new profile (Terminal > Preferences > Profiles > +) and try again." \
        "You can safely delete the created profile after the installation."
        exit 1
      fi

      LEFT_WRAPPER="["
      RIGHT_WRAPPER="]"
      PALETTE_DELIM="', '"

      apply_gtk
    else
      BASE_DIR="/apps/gnome-terminal/profiles/"
      PROFILE_LIST_KEY="${BASE_DIR/profiles/global}profile_list"
      LEGACY_BOLD=true

      if [[ -z "${GCONF}" ]]; then
        printserr "Error gconftool not found!" \
        "This looks like a pre-3.8 GNOME Terminal, which needs gconftool-2 to read its profile settings." \
        "sudo apt install gconf2? or export GCONF=/path/to/gconftool-2"
        exit 1
      fi

      : "${DEFAULT_SLUG:="$(${GCONF} read "${BASE_DIR}default_profile")"}"

      apply_gtk legacy
    fi
    ;;

  mate-terminal )
    BASE_DIR="/org/mate/terminal/profiles/"
    PROFILE_LIST_KEY="${BASE_DIR/profiles/global}profile-list"
    LEGACY_BOLD=true

    : "${DEFAULT_SLUG:="$(${DCONF} read "${BASE_DIR/profiles/global}default-profile" | tr -d \')"}"

    # MATE Terminal ships the default profile as a schema default, and `dconf`
    # only reports values the user has set, so this reads back empty until a
    # profile is added or renamed. `gsettings` does honour schema defaults.
    if [[ -z "${DEFAULT_SLUG}" ]] && [[ -n "${GS}" ]]; then
      DEFAULT_SLUG="$(${GS} get org.mate.terminal.global default-profile | tr -d \')"
    fi
    seed_profile_list_from_gsettings "${PROFILE_LIST_KEY}" "org.mate.terminal.global" "profile-list"

    if [[ -z "${DEFAULT_SLUG}" ]]; then
      printserr "Error, no saved profiles found!" \
      "Possible fix, create a new profile (MATE Terminal > Edit > Profiles > New) and try again." \
      "You can safely delete the created profile after the installation."
      exit 1
    fi

    PALETTE_DELIM=":"

    apply_gtk
    ;;

  tilix )
    BASE_DIR="/com/gexperts/Tilix/profiles/"
    PROFILE_LIST_KEY="${BASE_DIR}list"

    : "${DEFAULT_SLUG:="$(${DCONF} read "${BASE_DIR}default" | tr -d \')"}"

    # Tilix ships the default profile as a schema default, and dconf only
    # reports values the user has set, so this reads back empty until a
    # profile is added or renamed. `gsettings` does honour schema defaults.
    if [[ -z "${DEFAULT_SLUG}" ]] && [[ -n "${GS}" ]]; then
      DEFAULT_SLUG="$(${GS} get com.gexperts.Tilix.ProfilesList default | tr -d \')"
    fi
    seed_profile_list_from_gsettings "${PROFILE_LIST_KEY}" "com.gexperts.Tilix.ProfilesList" "list"

    if [[ -z "${DEFAULT_SLUG}" ]]; then
      printserr "Error, no saved profiles found!" \
      "Possible fix, create a new profile (Tilix > Preferences > Profiles > +, then Close) and try again." \
      "You can safely delete the created profile after the installation."
      exit 1
    fi

    LEFT_WRAPPER="["
    RIGHT_WRAPPER="]"
    PALETTE_DELIM="', '"

    apply_tilixschemes
    apply_gtk
    ;;

  xfce4-terminal )
    apply_xfce4-terminal
    ;;

  alacritty )
    apply_alacritty
    ;;

  terminator )
    apply_terminator
  ;;

  contour )
    apply_contour
    ;;

  cosmic-term )
    apply_cosmic
    ;;

  blackbox* )
    apply_blackbox
    ;;

  foot )
    apply_foot
    ;;

  ghostty )
    apply_ghostty
    ;;

  kitty )
    apply_kitty
    ;;

  kmscon )
    apply_kmscon
    ;;

  konsole )
    apply_konsole
    ;;

  linux )
    apply_linux_vt
    ;;

  termux )
    apply_termux
    ;;

  wezterm )
    apply_wezterm
    ;;

  vscode )
    apply_vscode
    ;;

  windows-terminal )
    apply_windows_terminal
    ;;

  xterm )
    apply_xterm
    ;;

  zellij )
    apply_zellij
    ;;

  * )
    printserr "Unsupported terminal!"                         \
    ""                                                        \
    "Supported terminals:"                                    \
    "   alacritty"                                            \
    "   mintty (and derivatives)"                             \
    "   guake"                                                \
    "   iTerm.app (iTerm2)"                                   \
    "   pantheon-terminal"                                    \
    "   io.elementary.t* (elementary terminal)"               \
    "   mate-terminal"                                        \
    "   gnome-terminal"                                       \
    "   tilix"                                                \
    "   xfce4-terminal"                                       \
    "   blackbox (Black Box)"                                 \
    "   contour"                                              \
    "   cosmic-term (COSMIC Terminal)"                        \
    "   foot"                                                 \
    "   ghostty"                                              \
    "   kitty"                                                \
    "   kmscon"                                               \
    "   konsole"                                              \
    "   linux (linux vt)"                                     \
    "   terminator"                                           \
    "   termux"                                               \
    "   wezterm"                                              \
    "   vscode (VS Code integrated terminal)"                 \
    "   windows-terminal (Windows Terminal, experimental)"    \
    "   xterm"                                                \
    "   zellij"                                               \
    ""                                                        \
    "If you believe you have received this message in error," \
    "try manually setting env \`TERMINAL' with the value above." \
    "hint: ps -o comm= -p \$PPID"
    exit 1
    ;;

esac

unset PROFILE_NAME
unset PROFILE_SLUG
unset DEFAULT_SLUG
