#!/usr/bin/env bash

export PROFILE_NAME="Condo - The Fallen Butler"

export COLOR_01="#3C2B42"           # Black (Host)
export COLOR_02="#EB7E63"           # Red (Syntax string)
export COLOR_03="#88B24B"           # Green (Command)
export COLOR_04="#C49A4A"           # Yellow (Command second)
export COLOR_05="#7BA4D9"           # Blue (Path)
export COLOR_06="#B590D0"           # Magenta (Syntax var)
export COLOR_07="#74ADB0"           # Cyan (Prompt)
export COLOR_08="#E3E1DB"           # White

export COLOR_09="#75657C"           # Bright Black
export COLOR_10="#FFAD8D"           # Bright Red (Command error)
export COLOR_11="#B7D176"           # Bright Green (Exec)
export COLOR_12="#E2BF7D"           # Bright Yellow
export COLOR_13="#A3C7F6"           # Bright Blue (Folder)
export COLOR_14="#D5B5EE"           # Bright Magenta
export COLOR_15="#9ECFD1"           # Bright Cyan
export COLOR_16="#F6F5F1"           # Bright White

export BACKGROUND_COLOR="#221227"   # Background
export FOREGROUND_COLOR="#E3E1DB"   # Foreground (Text)

export CURSOR_COLOR="#EFA187" # Cursor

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
