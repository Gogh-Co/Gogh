#!/usr/bin/env bash

export PROFILE_NAME="Knurl Patina Light"

export COLOR_01="#272727"           # Black (Host)
export COLOR_02="#CD1526"           # Red (Syntax string)
export COLOR_03="#15761F"           # Green (Command)
export COLOR_04="#8C6C00"           # Yellow (Command second)
export COLOR_05="#0063C9"           # Blue (Path)
export COLOR_06="#006A2E"           # Magenta (Syntax var)
export COLOR_07="#007D87"           # Cyan (Prompt)
export COLOR_08="#636363"           # White

export COLOR_09="#6F6F6F"           # Bright Black
export COLOR_10="#CD1526"           # Bright Red (Command error)
export COLOR_11="#15761F"           # Bright Green (Exec)
export COLOR_12="#8C6C00"           # Bright Yellow
export COLOR_13="#0063C9"           # Bright Blue (Folder)
export COLOR_14="#006A2E"           # Bright Magenta
export COLOR_15="#007D87"           # Bright Cyan
export COLOR_16="#747474"           # Bright White

export BACKGROUND_COLOR="#FFFFFF"   # Background
export FOREGROUND_COLOR="#3D3D3D"   # Foreground (Text)

export CURSOR_COLOR="#CB5802" # Cursor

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
