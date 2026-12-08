#!/usr/bin/env bash

export PROFILE_NAME="De Amaral - Piramide D"

export COLOR_01="#3D3021"           # Black (Host)
export COLOR_02="#FFCCA1"           # Red (Syntax string)
export COLOR_03="#F3D4A5"           # Green (Command)
export COLOR_04="#FFE7B0"           # Yellow (Command second)
export COLOR_05="#ECD3B4"           # Blue (Path)
export COLOR_06="#F2D0B8"           # Magenta (Syntax var)
export COLOR_07="#EBE0CB"           # Cyan (Prompt)
export COLOR_08="#EBDCC2"           # White

export COLOR_09="#DCC7AF"           # Bright Black
export COLOR_10="#FFD9B9"           # Bright Red (Command error)
export COLOR_11="#FFDDAA"           # Bright Green (Exec)
export COLOR_12="#FFF2D4"           # Bright Yellow
export COLOR_13="#FFDBAB"           # Bright Blue (Folder)
export COLOR_14="#FFD9BE"           # Bright Magenta
export COLOR_15="#FAE9CA"           # Bright Cyan
export COLOR_16="#FFFBF5"           # Bright White

export BACKGROUND_COLOR="#95621C"   # Background
export FOREGROUND_COLOR="#FFFBF5"   # Foreground (Text)

export CURSOR_COLOR="#F7E2B8" # Cursor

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
