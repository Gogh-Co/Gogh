#!/usr/bin/env bash

export PROFILE_NAME="TerminalStyles Sober"

export COLOR_01="#0A0A0A"           # Black (Host)
export COLOR_02="#A85050"           # Red (Syntax string)
export COLOR_03="#6E8E6E"           # Green (Command)
export COLOR_04="#A89878"           # Yellow (Command second)
export COLOR_05="#7A9999"           # Blue (Path)
export COLOR_06="#8A7A8A"           # Magenta (Syntax var)
export COLOR_07="#8A9B9B"           # Cyan (Prompt)
export COLOR_08="#D5D5D5"           # White

export COLOR_09="#4A4A4A"           # Bright Black
export COLOR_10="#C87878"           # Bright Red (Command error)
export COLOR_11="#8EAE8E"           # Bright Green (Exec)
export COLOR_12="#C8B898"           # Bright Yellow
export COLOR_13="#9AB8B8"           # Bright Blue (Folder)
export COLOR_14="#AA9AAA"           # Bright Magenta
export COLOR_15="#A8B9B9"           # Bright Cyan
export COLOR_16="#F0F0F0"           # Bright White

export BACKGROUND_COLOR="#0A0A0A"   # Background
export FOREGROUND_COLOR="#D5D5D5"   # Foreground (Text)

export CURSOR_COLOR="#D5D5D5" # Cursor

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
