#!/usr/bin/env bash

export PROFILE_NAME="Demuth - My Egypt"

export COLOR_01="#1A1B1C"           # Black (Host)
export COLOR_02="#E44919"           # Red (Syntax string)
export COLOR_03="#648B1F"           # Green (Command)
export COLOR_04="#B07205"           # Yellow (Command second)
export COLOR_05="#0075D3"           # Blue (Path)
export COLOR_06="#D65072"           # Magenta (Syntax var)
export COLOR_07="#068AB0"           # Cyan (Prompt)
export COLOR_08="#D2CFC8"           # White

export COLOR_09="#656F77"           # Bright Black
export COLOR_10="#CB3803"           # Bright Red (Command error)
export COLOR_11="#547904"           # Bright Green (Exec)
export COLOR_12="#986303"           # Bright Yellow
export COLOR_13="#0467B9"           # Bright Blue (Folder)
export COLOR_14="#D70E5D"           # Bright Magenta
export COLOR_15="#057799"           # Bright Cyan
export COLOR_16="#E6E3DB"           # Bright White

export BACKGROUND_COLOR="#F7F3EB"   # Background
export FOREGROUND_COLOR="#1A1B1C"   # Foreground (Text)

export CURSOR_COLOR="#A2401F" # Cursor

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
