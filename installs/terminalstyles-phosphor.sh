#!/usr/bin/env bash

export PROFILE_NAME="TerminalStyles Phosphor"

export COLOR_01="#020D02"           # Black (Host)
export COLOR_02="#B37400"           # Red (Syntax string)
export COLOR_03="#1FAA3F"           # Green (Command)
export COLOR_04="#C28F00"           # Yellow (Command second)
export COLOR_05="#2F9E5F"           # Blue (Path)
export COLOR_06="#3AA86F"           # Magenta (Syntax var)
export COLOR_07="#24B06A"           # Cyan (Prompt)
export COLOR_08="#8FDC9B"           # White

export COLOR_09="#2F6B3A"           # Bright Black
export COLOR_10="#FFB000"           # Bright Red (Command error)
export COLOR_11="#33FF5E"           # Bright Green (Exec)
export COLOR_12="#FFC733"           # Bright Yellow
export COLOR_13="#5FD98F"           # Bright Blue (Folder)
export COLOR_14="#72E0A2"           # Bright Magenta
export COLOR_15="#4CE6A0"           # Bright Cyan
export COLOR_16="#D6FFE0"           # Bright White

export BACKGROUND_COLOR="#020D02"   # Background
export FOREGROUND_COLOR="#33FF5E"   # Foreground (Text)

export CURSOR_COLOR="#FFB000" # Cursor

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
