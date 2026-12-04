#!/usr/bin/env bash

export PROFILE_NAME="One Dark Classic - Warm"

export COLOR_01="#191A1C"           # Black (Host)
export COLOR_02="#E16D77"           # Red (Syntax string)
export COLOR_03="#99BC80"           # Green (Command)
export COLOR_04="#DFBE81"           # Yellow (Command second)
export COLOR_05="#68AEE8"           # Blue (Path)
export COLOR_06="#C27FD7"           # Magenta (Syntax var)
export COLOR_07="#5FAFB9"           # Cyan (Prompt)
export COLOR_08="#B1B4B9"           # White

export COLOR_09="#646568"           # Bright Black
export COLOR_10="#E16D77"           # Bright Red (Command error)
export COLOR_11="#99BC80"           # Bright Green (Exec)
export COLOR_12="#DFBE81"           # Bright Yellow
export COLOR_13="#68AEE8"           # Bright Blue (Folder)
export COLOR_14="#C27FD7"           # Bright Magenta
export COLOR_15="#5FAFB9"           # Bright Cyan
export COLOR_16="#B1B4B9"           # Bright White

export BACKGROUND_COLOR="#2C2D30"   # Background
export FOREGROUND_COLOR="#B1B4B9"   # Foreground (Text)

export CURSOR_COLOR="#B1B4B9" # Cursor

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
