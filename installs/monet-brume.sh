#!/usr/bin/env bash

export PROFILE_NAME="Monet - Brume"

export COLOR_01="#202F2C"           # Black (Host)
export COLOR_02="#FF8D6A"           # Red (Syntax string)
export COLOR_03="#9BBBA1"           # Green (Command)
export COLOR_04="#CCAB7F"           # Yellow (Command second)
export COLOR_05="#8DB8CE"           # Blue (Path)
export COLOR_06="#D5A2A1"           # Magenta (Syntax var)
export COLOR_07="#8DBCB8"           # Cyan (Prompt)
export COLOR_08="#C7C5B6"           # White

export COLOR_09="#7E8A80"           # Bright Black
export COLOR_10="#FFBBA6"           # Bright Red (Command error)
export COLOR_11="#BBD6BF"           # Bright Green (Exec)
export COLOR_12="#E5C9A3"           # Bright Yellow
export COLOR_13="#AFD4E7"           # Bright Blue (Folder)
export COLOR_14="#EEC1C0"           # Bright Magenta
export COLOR_15="#AFD7D4"           # Bright Cyan
export COLOR_16="#F1EFE4"           # Bright White

export BACKGROUND_COLOR="#31413B"   # Background
export FOREGROUND_COLOR="#E0DACC"   # Foreground (Text)

export CURSOR_COLOR="#F77C56" # Cursor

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
