#!/usr/bin/env bash

export PROFILE_NAME="mgruv light"

export COLOR_01="#403D35"           # Black (Host)
export COLOR_02="#A15C58"           # Red (Syntax string)
export COLOR_03="#586F4B"           # Green (Command)
export COLOR_04="#89671F"           # Yellow (Command second)
export COLOR_05="#4D6F85"           # Blue (Path)
export COLOR_06="#80617D"           # Magenta (Syntax var)
export COLOR_07="#466C68"           # Cyan (Prompt)
export COLOR_08="#E7E0D3"           # White

export COLOR_09="#716C60"           # Bright Black
export COLOR_10="#7C4441"           # Bright Red (Command error)
export COLOR_11="#40573A"           # Bright Green (Exec)
export COLOR_12="#75561D"           # Bright Yellow
export COLOR_13="#3F5B72"           # Bright Blue (Folder)
export COLOR_14="#644B64"           # Bright Magenta
export COLOR_15="#355550"           # Bright Cyan
export COLOR_16="#FCFAF5"           # Bright White

export BACKGROUND_COLOR="#F6F3EB"   # Background
export FOREGROUND_COLOR="#575348"   # Foreground (Text)

export CURSOR_COLOR="#625D51" # Cursor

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
