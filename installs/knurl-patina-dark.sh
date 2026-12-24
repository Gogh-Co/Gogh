#!/usr/bin/env bash

export PROFILE_NAME="Knurl Patina Dark"

export COLOR_01="#5B5B5B"           # Black (Host)
export COLOR_02="#FF5C59"           # Red (Syntax string)
export COLOR_03="#64BD65"           # Green (Command)
export COLOR_04="#CCA539"           # Yellow (Command second)
export COLOR_05="#6EACFF"           # Blue (Path)
export COLOR_06="#5CC678"           # Magenta (Syntax var)
export COLOR_07="#37B9C6"           # Cyan (Prompt)
export COLOR_08="#D4D4D4"           # White

export COLOR_09="#8F8F8F"           # Bright Black
export COLOR_10="#FF5C59"           # Bright Red (Command error)
export COLOR_11="#64BD65"           # Bright Green (Exec)
export COLOR_12="#CCA539"           # Bright Yellow
export COLOR_13="#6EACFF"           # Bright Blue (Folder)
export COLOR_14="#5CC678"           # Bright Magenta
export COLOR_15="#37B9C6"           # Bright Cyan
export COLOR_16="#FFFFFF"           # Bright White

export BACKGROUND_COLOR="#202020"   # Background
export FOREGROUND_COLOR="#D4D4D4"   # Foreground (Text)

export CURSOR_COLOR="#FE833E" # Cursor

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
