#!/usr/bin/env bash

export PROFILE_NAME="Overprint Night"

export COLOR_01="#5C5467"           # Black (Host)
export COLOR_02="#FFA4B2"           # Red (Syntax string)
export COLOR_03="#9ECE6A"           # Green (Command)
export COLOR_04="#E0AF68"           # Yellow (Command second)
export COLOR_05="#7AA2F7"           # Blue (Path)
export COLOR_06="#BB9AF7"           # Magenta (Syntax var)
export COLOR_07="#85CDC7"           # Cyan (Prompt)
export COLOR_08="#DFDAE3"           # White

export COLOR_09="#897E94"           # Bright Black
export COLOR_10="#FCB9C5"           # Bright Red (Command error)
export COLOR_11="#B6D891"           # Bright Green (Exec)
export COLOR_12="#E6C18F"           # Bright Yellow
export COLOR_13="#9CB8F6"           # Bright Blue (Folder)
export COLOR_14="#DFBBFB"           # Bright Magenta
export COLOR_15="#A4D7D4"           # Bright Cyan
export COLOR_16="#F4F0F5"           # Bright White

export BACKGROUND_COLOR="#100D16"   # Background
export FOREGROUND_COLOR="#F4F0F5"   # Foreground (Text)

export CURSOR_COLOR="#D3A4FF" # Cursor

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
