#!/usr/bin/env bash

export PROFILE_NAME="Clear Paper"

export COLOR_01="#1A1713"           # Black (Host)
export COLOR_02="#891919"           # Red (Syntax string)
export COLOR_03="#095225"           # Green (Command)
export COLOR_04="#594300"           # Yellow (Command second)
export COLOR_05="#0A3C8C"           # Blue (Path)
export COLOR_06="#6B1A63"           # Magenta (Syntax var)
export COLOR_07="#004D61"           # Cyan (Prompt)
export COLOR_08="#3D372F"           # White

export COLOR_09="#4A4239"           # Bright Black
export COLOR_10="#8B171C"           # Bright Red (Command error)
export COLOR_11="#095227"           # Bright Green (Exec)
export COLOR_12="#5A4300"           # Bright Yellow
export COLOR_13="#13419A"           # Bright Blue (Folder)
export COLOR_14="#781E72"           # Bright Magenta
export COLOR_15="#004D62"           # Bright Cyan
export COLOR_16="#26221C"           # Bright White

export BACKGROUND_COLOR="#FAF7F0"   # Background
export FOREGROUND_COLOR="#1A1713"   # Foreground (Text)

export CURSOR_COLOR="#1A1713" # Cursor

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
