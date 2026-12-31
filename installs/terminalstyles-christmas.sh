#!/usr/bin/env bash

export PROFILE_NAME="TerminalStyles Christmas"

export COLOR_01="#0C1A36"           # Black (Host)
export COLOR_02="#FF3B3B"           # Red (Syntax string)
export COLOR_03="#4AE06A"           # Green (Command)
export COLOR_04="#FFD23A"           # Yellow (Command second)
export COLOR_05="#3BA0FF"           # Blue (Path)
export COLOR_06="#FF6FD0"           # Magenta (Syntax var)
export COLOR_07="#9DB2D4"           # Cyan (Prompt)
export COLOR_08="#E6EDF3"           # White

export COLOR_09="#2C4A80"           # Bright Black
export COLOR_10="#FF7A7A"           # Bright Red (Command error)
export COLOR_11="#8CF0A0"           # Bright Green (Exec)
export COLOR_12="#FFF4B0"           # Bright Yellow
export COLOR_13="#80C4FF"           # Bright Blue (Folder)
export COLOR_14="#FFA8E6"           # Bright Magenta
export COLOR_15="#D8E4F4"           # Bright Cyan
export COLOR_16="#FFFFFF"           # Bright White

export BACKGROUND_COLOR="#050A16"   # Background
export FOREGROUND_COLOR="#E6EDF3"   # Foreground (Text)

export CURSOR_COLOR="#FFD23A" # Cursor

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
