#!/usr/bin/env bash

export PROFILE_NAME="One Dark Classic - Warmer Light"

export COLOR_01="#D8CEBA"           # Black (Host)
export COLOR_02="#D0564A"           # Red (Syntax string)
export COLOR_03="#50954F"           # Green (Command)
export COLOR_04="#8B6115"           # Yellow (Command second)
export COLOR_05="#4071DB"           # Blue (Path)
export COLOR_06="#962B94"           # Magenta (Syntax var)
export COLOR_07="#1B7AAB"           # Cyan (Prompt)
export COLOR_08="#807C79"           # White

export COLOR_09="#9F9A97"           # Bright Black
export COLOR_10="#D0564A"           # Bright Red (Command error)
export COLOR_11="#50954F"           # Bright Green (Exec)
export COLOR_12="#8B6115"           # Bright Yellow
export COLOR_13="#4071DB"           # Bright Blue (Folder)
export COLOR_14="#962B94"           # Bright Magenta
export COLOR_15="#1B7AAB"           # Bright Cyan
export COLOR_16="#3A342F"           # Bright White

export BACKGROUND_COLOR="#F6ECD7"   # Background
export FOREGROUND_COLOR="#3A342F"   # Foreground (Text)

export CURSOR_COLOR="#3A342F" # Cursor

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
