#!/usr/bin/env bash

export PROFILE_NAME="Pelton - Ahmi in Egypt"

export COLOR_01="#1D1F48"           # Black (Host)
export COLOR_02="#F44F5D"           # Red (Syntax string)
export COLOR_03="#37B085"           # Green (Command)
export COLOR_04="#E9A129"           # Yellow (Command second)
export COLOR_05="#578EF8"           # Blue (Path)
export COLOR_06="#C372DB"           # Magenta (Syntax var)
export COLOR_07="#2BB3B7"           # Cyan (Prompt)
export COLOR_08="#E2D6C2"           # White

export COLOR_09="#434784"           # Bright Black
export COLOR_10="#FA8D87"           # Bright Red (Command error)
export COLOR_11="#6BD2A8"           # Bright Green (Exec)
export COLOR_12="#FCCC72"           # Bright Yellow
export COLOR_13="#8BB5FA"           # Bright Blue (Folder)
export COLOR_14="#DD92F4"           # Bright Magenta
export COLOR_15="#74D3D8"           # Bright Cyan
export COLOR_16="#F6F1E7"           # Bright White

export BACKGROUND_COLOR="#12163B"   # Background
export FOREGROUND_COLOR="#EEC865"   # Foreground (Text)

export CURSOR_COLOR="#EEC865" # Cursor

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
