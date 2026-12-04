#!/usr/bin/env bash

export PROFILE_NAME="One Dark Classic - Warm Light"

export COLOR_01="#E2DCCF"           # Black (Host)
export COLOR_02="#DB6052"           # Red (Syntax string)
export COLOR_03="#599F58"           # Green (Command)
export COLOR_04="#946A21"           # Yellow (Command second)
export COLOR_05="#497BE5"           # Blue (Path)
export COLOR_06="#A0359D"           # Magenta (Syntax var)
export COLOR_07="#2883B4"           # Cyan (Prompt)
export COLOR_08="#86827F"           # White

export COLOR_09="#A5A09D"           # Bright Black
export COLOR_10="#DB6052"           # Bright Red (Command error)
export COLOR_11="#599F58"           # Bright Green (Exec)
export COLOR_12="#946A21"           # Bright Yellow
export COLOR_13="#497BE5"           # Bright Blue (Folder)
export COLOR_14="#A0359D"           # Bright Magenta
export COLOR_15="#2883B4"           # Bright Cyan
export COLOR_16="#3F3934"           # Bright White

export BACKGROUND_COLOR="#FFFAED"   # Background
export FOREGROUND_COLOR="#3F3934"   # Foreground (Text)

export CURSOR_COLOR="#3F3934" # Cursor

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
