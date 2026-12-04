#!/usr/bin/env bash

export PROFILE_NAME="One Dark Classic - Darker"

export COLOR_01="#0E1013"           # Black (Host)
export COLOR_02="#E55561"           # Red (Syntax string)
export COLOR_03="#8EBD6B"           # Green (Command)
export COLOR_04="#E2B86B"           # Yellow (Command second)
export COLOR_05="#4FA6ED"           # Blue (Path)
export COLOR_06="#BF68D9"           # Magenta (Syntax var)
export COLOR_07="#48B0BD"           # Cyan (Prompt)
export COLOR_08="#A0A8B7"           # White

export COLOR_09="#535965"           # Bright Black
export COLOR_10="#E55561"           # Bright Red (Command error)
export COLOR_11="#8EBD6B"           # Bright Green (Exec)
export COLOR_12="#E2B86B"           # Bright Yellow
export COLOR_13="#4FA6ED"           # Bright Blue (Folder)
export COLOR_14="#BF68D9"           # Bright Magenta
export COLOR_15="#48B0BD"           # Bright Cyan
export COLOR_16="#A0A8B7"           # Bright White

export BACKGROUND_COLOR="#1F2329"   # Background
export FOREGROUND_COLOR="#A0A8B7"   # Foreground (Text)

export CURSOR_COLOR="#A0A8B7" # Cursor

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
