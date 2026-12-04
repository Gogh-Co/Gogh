#!/usr/bin/env bash

export PROFILE_NAME="One Dark Classic - Darker Light"

export COLOR_01="#CFCFCF"           # Black (Host)
export COLOR_02="#D94C40"           # Red (Syntax string)
export COLOR_03="#479846"           # Green (Command)
export COLOR_04="#8F5F00"           # Yellow (Command second)
export COLOR_05="#376EE8"           # Blue (Path)
export COLOR_06="#9C189A"           # Magenta (Syntax var)
export COLOR_07="#007BB2"           # Cyan (Prompt)
export COLOR_08="#7A7D82"           # White

export COLOR_09="#999BA1"           # Bright Black
export COLOR_10="#D94C40"           # Bright Red (Command error)
export COLOR_11="#479846"           # Bright Green (Exec)
export COLOR_12="#8F5F00"           # Bright Yellow
export COLOR_13="#376EE8"           # Bright Blue (Folder)
export COLOR_14="#9C189A"           # Bright Magenta
export COLOR_15="#007BB2"           # Bright Cyan
export COLOR_16="#31353D"           # Bright White

export BACKGROUND_COLOR="#EDEDED"   # Background
export FOREGROUND_COLOR="#31353D"   # Foreground (Text)

export CURSOR_COLOR="#31353D" # Cursor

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
