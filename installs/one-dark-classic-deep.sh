#!/usr/bin/env bash

export PROFILE_NAME="One Dark Classic - Deep"

export COLOR_01="#0C0E15"           # Black (Host)
export COLOR_02="#F65866"           # Red (Syntax string)
export COLOR_03="#8BCD5B"           # Green (Command)
export COLOR_04="#EFBD5D"           # Yellow (Command second)
export COLOR_05="#41A7FC"           # Blue (Path)
export COLOR_06="#C75AE8"           # Magenta (Syntax var)
export COLOR_07="#34BFD0"           # Cyan (Prompt)
export COLOR_08="#93A4C3"           # White

export COLOR_09="#455574"           # Bright Black
export COLOR_10="#F65866"           # Bright Red (Command error)
export COLOR_11="#8BCD5B"           # Bright Green (Exec)
export COLOR_12="#EFBD5D"           # Bright Yellow
export COLOR_13="#41A7FC"           # Bright Blue (Folder)
export COLOR_14="#C75AE8"           # Bright Magenta
export COLOR_15="#34BFD0"           # Bright Cyan
export COLOR_16="#93A4C3"           # Bright White

export BACKGROUND_COLOR="#1A212E"   # Background
export FOREGROUND_COLOR="#93A4C3"   # Foreground (Text)

export CURSOR_COLOR="#93A4C3" # Cursor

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
