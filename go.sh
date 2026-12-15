#!/bin/bash

GOSH_REPO="jonathanstanley/gosh"
GOSH_REF="${GOSH_REF:-main}"
DRY_RUN=0
if [ "$1" = "--dry-run" ]; then
	DRY_RUN=1
fi

###############################################################################
# Load lib/checklist.sh and settings.yaml (local checkout or GitHub raw)      #
###############################################################################
SCRIPT_DIR=""
if [ -f "${BASH_SOURCE[0]}" ]; then
	SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/lib/checklist.sh" ] && [ -f "$SCRIPT_DIR/settings.yaml" ]; then
	# shellcheck source=lib/checklist.sh
	source "$SCRIPT_DIR/lib/checklist.sh"
	SETTINGS_YAML="$(cat "$SCRIPT_DIR/settings.yaml")"
else
	RAW_BASE="https://raw.githubusercontent.com/${GOSH_REPO}/${GOSH_REF}"
	eval "$(curl -fsSL "${RAW_BASE}/lib/checklist.sh")"
	SETTINGS_YAML="$(curl -fsSL "${RAW_BASE}/settings.yaml")"
fi

###############################################################################
# Minimal YAML parser for settings.yaml                                       #
###############################################################################
ITEM_IDS=()
ITEM_LABELS=()
ITEM_CHECKED=()
ITEM_KIND=()    # section | cask | mas | run
ITEM_VALUE=()   # cask name | mas id | shell command

load_settings_yaml() {
	local idx=-1
	local in_block=0
	local line

	while IFS= read -r line || [ -n "$line" ]; do
		# Strip carriage return if present
		line="${line%$'\r'}"

		# Multi-line `run: |` block (6+ leading spaces)
		if [ $in_block -eq 1 ]; then
			if [[ "$line" == "      "* ]]; then
				ITEM_VALUE[$idx]+="${line#      }"$'\n'
				continue
			elif [ -z "${line// /}" ]; then
				continue
			else
				in_block=0
			fi
		fi

		# Skip blank lines and comments
		if [ -z "${line// /}" ] || [[ "$line" == \#* ]] || [[ "$line" =~ ^[[:space:]]*# ]]; then
			continue
		fi

		if [[ "$line" != " "* ]] && [[ "$line" == *: ]]; then
			# Top-level section header: "Section Name:"
			ITEM_IDS+=("")
			ITEM_LABELS+=("${line%:}")
			ITEM_CHECKED+=(-1)
			ITEM_KIND+=("section")
			ITEM_VALUE+=("")
			idx=$((${#ITEM_LABELS[@]} - 1))
		elif [[ "$line" == "  - name: "* ]]; then
			ITEM_IDS+=("")
			ITEM_LABELS+=("${line#  - name: }")
			ITEM_CHECKED+=(1)
			ITEM_KIND+=("")
			ITEM_VALUE+=("")
			idx=$((${#ITEM_LABELS[@]} - 1))
		elif [[ "$line" == "    id: "* ]]; then
			ITEM_IDS[$idx]="${line#    id: }"
		elif [[ "$line" == "    cask: "* ]]; then
			ITEM_KIND[$idx]="cask"
			ITEM_VALUE[$idx]="${line#    cask: }"
		elif [[ "$line" == "    mas: "* ]]; then
			ITEM_KIND[$idx]="mas"
			ITEM_VALUE[$idx]="${line#    mas: }"
		elif [[ "$line" == "    run: |" ]]; then
			ITEM_KIND[$idx]="run"
			ITEM_VALUE[$idx]=""
			in_block=1
		elif [[ "$line" == "    run: "* ]]; then
			ITEM_KIND[$idx]="run"
			ITEM_VALUE[$idx]="${line#    run: }"
		fi
	done <<< "$SETTINGS_YAML"
}

load_settings_yaml

###############################################################################
# Helpers called by settings.yaml                                             #
###############################################################################
set_gravatar_picture() {
	if [ -z "$USERPICTURE" ]; then
		return
	fi
	local user_picture="/Library/User Pictures/user_picture.png"
	sudo curl -fsSL -o "$user_picture" "$USERPICTURE"
	if [ -f "$user_picture" ]; then
		sudo -u "$USER" dscl . delete "/Users/$USER" jpegphoto
		sudo -u "$USER" dscl . delete "/Users/$USER" Picture
		sudo dscl . create "/Users/$USER" Picture "$user_picture"
	else
		echo "Failed to set: $user_picture"
	fi
}

set_lostfound_notice() {
	if [ -n "$FULLNAME" ] || [ -n "$PHONE" ] || [ -n "$EMAIL" ]; then
		sudo defaults write /Library/Preferences/com.apple.loginwindow LoginwindowText "${LOSTFOUNDTEXT}"
	fi
}

###############################################################################
# Run Interactive Checklist                                                   #
###############################################################################
run_checklist

if [ $DRY_RUN -eq 1 ]; then
	echo "Dry run — would apply these changes:"
	for ((i = 0; i < ${#ITEM_LABELS[@]}; i++)); do
		if [ "${ITEM_CHECKED[$i]}" -eq 1 ]; then
			echo "  [x] ${ITEM_LABELS[$i]}"
		fi
	done
	exit 0
fi

###############################################################################
# Prompts (only asked if relevant items are selected)                         #
###############################################################################
FULLNAME=""
PHONE=""
EMAIL=""
LOSTFOUNDTEXT=""
USERPICTURE=""

if is_selected "sec_lostfound"; then
	echo "Enter contact info for the login screen lost/found notice (email is also used for your Gravatar user picture):"
	printf "Lost/found full name: "
	read -r FULLNAME </dev/tty
	printf "Lost/found phone number: "
	read -r PHONE </dev/tty
	printf "Lost/found email (also used for Gravatar): "
	read -r EMAIL </dev/tty
	LOSTFOUNDTEXT="If found, please contact ${FULLNAME}: ${PHONE}, ${EMAIL}"
elif is_selected "user_picture"; then
	printf "Email for Gravatar user picture: "
	read -r EMAIL </dev/tty
fi

if is_selected "user_picture" && [ -n "$EMAIL" ]; then
	GRAVATAR_HASH=$(printf '%s' "$EMAIL" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]' | md5 -q)
	USERPICTURE="https://www.gravatar.com/avatar/${GRAVATAR_HASH}?s=500.jpg"
fi

###############################################################################
# Sudo & Execution                                                            #
###############################################################################
echo "Enter admin password if prompted"
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

# Close System Preferences panes to avoid overriding settings
osascript -e 'tell application "System Preferences" to quit' 2>/dev/null

# Collect checked Homebrew casks & App Store apps
BREWFILE_CONTENT=""
for ((i = 0; i < ${#ITEM_LABELS[@]}; i++)); do
	if [ "${ITEM_CHECKED[$i]}" -eq 1 ]; then
		if [ "${ITEM_KIND[$i]}" = "cask" ]; then
			BREWFILE_CONTENT+=$'cask "'"${ITEM_VALUE[$i]}"$'"\n'
		elif [ "${ITEM_KIND[$i]}" = "mas" ]; then
			BREWFILE_CONTENT+=$'mas "'"${ITEM_LABELS[$i]}"$'", id: '"${ITEM_VALUE[$i]}"$'\n'
		fi
	fi
done

# Ensure Homebrew is installed if needed by selected apps
if [ -n "$BREWFILE_CONTENT" ] && ! which -s brew; then
	/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Run checked shell tasks (in order)
for ((i = 0; i < ${#ITEM_LABELS[@]}; i++)); do
	if [ "${ITEM_CHECKED[$i]}" -eq 1 ] && [ "${ITEM_KIND[$i]}" = "run" ]; then
		eval "${ITEM_VALUE[$i]}"
	fi
done

# Install checked Homebrew casks & Mac App Store apps
if [ -n "$BREWFILE_CONTENT" ]; then
	printf '%s' "$BREWFILE_CONTENT" | brew bundle --no-lock --file=-
fi
