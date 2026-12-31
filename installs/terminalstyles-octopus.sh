#!/usr/bin/env bash

export PROFILE_NAME="TerminalStyles Octopus"

export COLOR_01="#06223E"           # Black (Host)
export COLOR_02="#E8503A"           # Red (Syntax string)
export COLOR_03="#5AA84E"           # Green (Command)
export COLOR_04="#F8A060"           # Yellow (Command second)
export COLOR_05="#2A90C0"           # Blue (Path)
export COLOR_06="#C84AA0"           # Magenta (Syntax var)
export COLOR_07="#8AD0E4"           # Cyan (Prompt)
export COLOR_08="#FFE0CC"           # White

export COLOR_09="#4A7894"           # Bright Black
export COLOR_10="#FF7A5A"           # Bright Red (Command error)
export COLOR_11="#8AD07A"           # Bright Green (Exec)
export COLOR_12="#FFC890"           # Bright Yellow
export COLOR_13="#6AB8E0"           # Bright Blue (Folder)
export COLOR_14="#E05A7A"           # Bright Magenta
export COLOR_15="#E0F8FF"           # Bright Cyan
export COLOR_16="#FFF4DC"           # Bright White

export BACKGROUND_COLOR="#030C18"   # Background
export FOREGROUND_COLOR="#FFE0CC"   # Foreground (Text)

export CURSOR_COLOR="#F8A060" # Cursor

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
