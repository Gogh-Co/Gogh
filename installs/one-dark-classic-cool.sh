#!/usr/bin/env bash

export PROFILE_NAME="One Dark Classic - Cool"

export COLOR_01="#151820"           # Black (Host)
export COLOR_02="#EF5F6B"           # Red (Syntax string)
export COLOR_03="#97CA72"           # Green (Command)
export COLOR_04="#EBC275"           # Yellow (Command second)
export COLOR_05="#5AB0F6"           # Blue (Path)
export COLOR_06="#CA72E4"           # Magenta (Syntax var)
export COLOR_07="#4DBDCB"           # Cyan (Prompt)
export COLOR_08="#A5B0C5"           # White

export COLOR_09="#546178"           # Bright Black
export COLOR_10="#EF5F6B"           # Bright Red (Command error)
export COLOR_11="#97CA72"           # Bright Green (Exec)
export COLOR_12="#EBC275"           # Bright Yellow
export COLOR_13="#5AB0F6"           # Bright Blue (Folder)
export COLOR_14="#CA72E4"           # Bright Magenta
export COLOR_15="#4DBDCB"           # Bright Cyan
export COLOR_16="#A5B0C5"           # Bright White

export BACKGROUND_COLOR="#242B38"   # Background
export FOREGROUND_COLOR="#A5B0C5"   # Foreground (Text)

export CURSOR_COLOR="#A5B0C5" # Cursor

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
