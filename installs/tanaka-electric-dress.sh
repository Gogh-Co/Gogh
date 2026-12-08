#!/usr/bin/env bash

export PROFILE_NAME="Tanaka - Electric Dress"

export COLOR_01="#050608"           # Black (Host)
export COLOR_02="#FF2E30"           # Red (Syntax string)
export COLOR_03="#36B92B"           # Green (Command)
export COLOR_04="#FCA601"           # Yellow (Command second)
export COLOR_05="#4475F6"           # Blue (Path)
export COLOR_06="#FB3A7F"           # Magenta (Syntax var)
export COLOR_07="#03C3C3"           # Cyan (Prompt)
export COLOR_08="#CDCAC3"           # White

export COLOR_09="#73747C"           # Bright Black
export COLOR_10="#FE7802"           # Bright Red (Command error)
export COLOR_11="#6DE850"           # Bright Green (Exec)
export COLOR_12="#FDF708"           # Bright Yellow
export COLOR_13="#6D9FFE"           # Bright Blue (Folder)
export COLOR_14="#A670F3"           # Bright Magenta
export COLOR_15="#60EAE2"           # Bright Cyan
export COLOR_16="#F7F5EC"           # Bright White

export BACKGROUND_COLOR="#0E0F14"   # Background
export FOREGROUND_COLOR="#EEEBDF"   # Foreground (Text)

export CURSOR_COLOR="#FB4B19" # Cursor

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
