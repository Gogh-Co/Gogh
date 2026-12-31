#!/usr/bin/env bash

export PROFILE_NAME="TerminalStyles Golden Forest"

export COLOR_01="#1A1F0D"           # Black (Host)
export COLOR_02="#A85A2A"           # Red (Syntax string)
export COLOR_03="#7A8F3E"           # Green (Command)
export COLOR_04="#D4A017"           # Yellow (Command second)
export COLOR_05="#566743"           # Blue (Path)
export COLOR_06="#8B6F3A"           # Magenta (Syntax var)
export COLOR_07="#A9B87C"           # Cyan (Prompt)
export COLOR_08="#E8D68A"           # White

export COLOR_09="#3D4429"           # Bright Black
export COLOR_10="#D4825C"           # Bright Red (Command error)
export COLOR_11="#A8BF66"           # Bright Green (Exec)
export COLOR_12="#F4C948"           # Bright Yellow
export COLOR_13="#7A8A5E"           # Bright Blue (Folder)
export COLOR_14="#B8966A"           # Bright Magenta
export COLOR_15="#C8D4A0"           # Bright Cyan
export COLOR_16="#F5E8B8"           # Bright White

export BACKGROUND_COLOR="#0D1108"   # Background
export FOREGROUND_COLOR="#E8C873"   # Foreground (Text)

export CURSOR_COLOR="#FFB938" # Cursor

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
