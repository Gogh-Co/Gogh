#!/usr/bin/env bash

export PROFILE_NAME="TerminalStyles Skyline"

export COLOR_01="#0C0030"           # Black (Host)
export COLOR_02="#D02A63"           # Red (Syntax string)
export COLOR_03="#2FBD6B"           # Green (Command)
export COLOR_04="#B89A84"           # Yellow (Command second)
export COLOR_05="#0071FF"           # Blue (Path)
export COLOR_06="#9440AB"           # Magenta (Syntax var)
export COLOR_07="#0095C8"           # Cyan (Prompt)
export COLOR_08="#B8C8F8"           # White

export COLOR_09="#5F6BB0"           # Bright Black
export COLOR_10="#FF2E7A"           # Bright Red (Command error)
export COLOR_11="#42FF8E"           # Bright Green (Exec)
export COLOR_12="#D7B7A1"           # Bright Yellow
export COLOR_13="#0095FF"           # Bright Blue (Folder)
export COLOR_14="#BD57D7"           # Bright Magenta
export COLOR_15="#00BCFF"           # Bright Cyan
export COLOR_16="#E8ECFF"           # Bright White

export BACKGROUND_COLOR="#130047"   # Background
export FOREGROUND_COLOR="#E8ECFF"   # Foreground (Text)

export CURSOR_COLOR="#42FF8E" # Cursor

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
