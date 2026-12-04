#!/usr/bin/env bash

export PROFILE_NAME="One Dark Classic - Deep Light"

export COLOR_01="#C9CFDB"           # Black (Host)
export COLOR_02="#EA2F28"           # Red (Syntax string)
export COLOR_03="#2C9C30"           # Green (Command)
export COLOR_04="#975B00"           # Yellow (Command second)
export COLOR_05="#2467FF"           # Blue (Path)
export COLOR_06="#A800A7"           # Magenta (Syntax var)
export COLOR_07="#007BC1"           # Cyan (Prompt)
export COLOR_08="#757D8E"           # White

export COLOR_09="#939CAD"           # Bright Black
export COLOR_10="#EA2F28"           # Bright Red (Command error)
export COLOR_11="#2C9C30"           # Bright Green (Exec)
export COLOR_12="#975B00"           # Bright Yellow
export COLOR_13="#2467FF"           # Bright Blue (Folder)
export COLOR_14="#A800A7"           # Bright Magenta
export COLOR_15="#007BC1"           # Bright Cyan
export COLOR_16="#29354D"           # Bright White

export BACKGROUND_COLOR="#E7EDF9"   # Background
export FOREGROUND_COLOR="#29354D"   # Foreground (Text)

export CURSOR_COLOR="#29354D" # Cursor

apply_theme() {
    if [[ -e "${GOGH_APPLY_SCRIPT}" ]]; then
      bash "${GOGH_APPLY_SCRIPT}"
    elif [[ -e "${PARENT_PATH}/apply-colors.sh" ]]; then
      bash "${PARENT_PATH}/apply-colors.sh"
    elif [[ -e "${SCRIPT_PATH}/apply-colors.sh" ]]; then
      bash "${SCRIPT_PATH}/apply-colors.sh"
    else
      printf '\n%s\n' "Error: Couldn't find apply-colors.sh" 1>&2
      exit 1
    fi
}

# | ===========================================================================
# | Apply Colors
# | ===========================================================================
SCRIPT_PATH="${SCRIPT_PATH:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
PARENT_PATH="$(dirname "${SCRIPT_PATH}")"

if [ -z "${GOGH_NONINTERACTIVE+no}" ]; then
    apply_theme
else
    apply_theme 1>/dev/null
fi
