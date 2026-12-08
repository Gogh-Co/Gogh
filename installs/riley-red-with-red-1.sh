#!/usr/bin/env bash

export PROFILE_NAME="Riley - Red with Red 1"

export COLOR_01="#001437"           # Black (Host)
export COLOR_02="#951600"           # Red (Syntax string)
export COLOR_03="#005724"           # Green (Command)
export COLOR_04="#694200"           # Yellow (Command second)
export COLOR_05="#003FB7"           # Blue (Path)
export COLOR_06="#890085"           # Magenta (Syntax var)
export COLOR_07="#005261"           # Cyan (Prompt)
export COLOR_08="#FEE3E9"           # White

export COLOR_09="#174A92"           # Bright Black
export COLOR_10="#7F3300"           # Bright Red (Command error)
export COLOR_11="#295400"           # Bright Green (Exec)
export COLOR_12="#614700"           # Bright Yellow
export COLOR_13="#3D00E9"           # Bright Blue (Folder)
export COLOR_14="#7D00A1"           # Bright Magenta
export COLOR_15="#005458"           # Bright Cyan
export COLOR_16="#FFF8F9"           # Bright White

export BACKGROUND_COLOR="#F97D9E"   # Background
export FOREGROUND_COLOR="#001437"   # Foreground (Text)

export CURSOR_COLOR="#001437" # Cursor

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
