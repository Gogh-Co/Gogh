#!/usr/bin/env bash

export PROFILE_NAME="One Dark Classic - Cool Light"

export COLOR_01="#D8DCE4"           # Black (Host)
export COLOR_02="#ED4B3F"           # Red (Syntax string)
export COLOR_03="#45A345"           # Green (Command)
export COLOR_04="#9C6600"           # Yellow (Command second)
export COLOR_05="#3775FF"           # Blue (Path)
export COLOR_06="#AC09AB"           # Magenta (Syntax var)
export COLOR_07="#0084C4"           # Cyan (Prompt)
export COLOR_08="#7D838E"           # White

export COLOR_09="#9CA2AD"           # Bright Black
export COLOR_10="#ED4B3F"           # Bright Red (Command error)
export COLOR_11="#45A345"           # Bright Green (Exec)
export COLOR_12="#9C6600"           # Bright Yellow
export COLOR_13="#3775FF"           # Bright Blue (Folder)
export COLOR_14="#AC09AB"           # Bright Magenta
export COLOR_15="#0084C4"           # Bright Cyan
export COLOR_16="#323B4A"           # Bright White

export BACKGROUND_COLOR="#F6FAFF"   # Background
export FOREGROUND_COLOR="#323B4A"   # Foreground (Text)

export CURSOR_COLOR="#323B4A" # Cursor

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
