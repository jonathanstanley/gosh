#!/bin/bash

###############################################################################
# Notes                                                                       #
###############################################################################
# How to find changes to settings:
# find . -mmin -1 -type f -exec ls -l {} +
# ** OR
# $ defaults read > before
# $ defaults read > after
# $ code --diff before after

DRY_RUN=0
if [ "$1" = "--dry-run" ]; then
	DRY_RUN=1
fi

###############################################################################
# Checklist Definition                                                        #
###############################################################################
ITEM_IDS=()
ITEM_LABELS=()
ITEM_CHECKED=()

add_section() {
	ITEM_IDS+=("")
	ITEM_LABELS+=("$1")
	ITEM_CHECKED+=(-1)
}

add_item() {
	ITEM_IDS+=("$1")
	ITEM_LABELS+=("$2")
	ITEM_CHECKED+=(1)
}

is_selected() {
	local target="$1"
	local i
	for ((i = 0; i < ${#ITEM_IDS[@]}; i++)); do
		if [ "${ITEM_IDS[$i]}" = "$target" ]; then
			[ "${ITEM_CHECKED[$i]}" -eq 1 ]
			return $?
		fi
	done
	return 1
}

add_section "Homebrew & Apps"
add_item "brew_core"          "Install Homebrew"
add_item "app_affinity"       "Affinity"
add_item "app_brave"          "Brave Browser"
add_item "app_chrome"         "Google Chrome"
add_item "app_grok_bot"       "Grok Bot"
add_item "app_t3_code"        "T3 Code"
add_item "app_tailscale"      "Tailscale"
add_item "app_vscode"         "Visual Studio Code"
add_item "app_vlc"            "VLC"
add_item "app_prime_video"    "Amazon Prime Video (App Store)"

add_section "Account"
add_item "user_picture"       "Set Gravatar user picture"

add_section "Security & Privacy"
add_item "sec_lostfound"      "Set lost/found login message"
add_item "sec_hipaa"          "Run HIPAA compliance script"
add_item "ui_crash_reporter"  "Disable crash reporter"
add_item "ui_recent_items"    "Disable recent items in dialogs"

add_section "Irritants"
add_item "ui_chime"           "Mute startup chime"
add_item "ui_autocorrect"     "Disable autocorrect, auto-caps & smart quotes"
add_item "ui_media_keys"      "Disable iTunes/Music media keys"
add_item "sec_quarantine"     "Disable downloaded app warning"
add_item "finder_ext_warning" "Disable file extension change warning"
add_item "finder_trash_warn"  "Disable empty Trash warning"
add_item "tm_no_prompt"       "Disable Time Machine new disk prompts"
add_item "photos_no_hotplug"  "Stop Photos auto-opening on plug-in"
add_item "ui_printer_quit"    "Auto-quit printer app when done"
add_item "finder_dsstore"     "Skip .DS_Store on network & USB drives"

add_section "Power User"
add_item "finder_extensions"  "Show all file extensions"
add_item "finder_bars"        "Show status bar & path bar"
add_item "finder_volumes"     "Show /Volumes folder"
add_item "finder_quit"        "Allow quitting Finder (Cmd+Q)"
add_item "ui_panels"          "Expand save & print dialogs"
add_item "chrome_print"       "Expand Chrome print dialog"
add_item "finder_getinfo"     "Expand Get Info panes"
add_item "finder_search"      "Search current folder by default"
add_item "finder_animations"  "Disable Finder animations"

add_section "Menu Bar"
add_item "ui_battery"         "Show battery percentage"
add_item "ui_menubar_icons"   "Hide WiFi & Spotlight icons"
add_item "ui_input_menu"      "Hide language / flag menu"
add_item "ui_notif_center"    "Disable Notification Center"

add_section "Finder"
add_item "finder_home"        "Open new windows in Home"
add_item "finder_column_view" "Use column view by default"
add_item "finder_sidebar"     "Show ejectables & servers in sidebar (hide disks)"
add_item "finder_tags"        "Hide recent tags"

add_section "Dock & Spaces"
add_item "dock_autohide"      "Auto-hide Dock (no delay)"
add_item "dock_size"          "Set icon size to 36px"
add_item "dock_wipe"          "Clear default Dock apps"
add_item "dock_recents"       "Hide recent apps"
add_item "dock_dashboard"     "Disable Dashboard"
add_item "dock_launchpad"     "Disable Launchpad pinch gesture & reset"
add_item "dock_mru_spaces"    "Keep Spaces in fixed order"

add_section "System"
add_item "ui_lidwake"         "Wake Mac when lid opens"
add_item "trackpad_tap"       "Enable tap to click"
add_item "screen_capture"     "Save screenshots to Desktop as PNG (no shadow)"
add_item "tm_disable_local"   "Disable local Time Machine backups"

###############################################################################
# Pure-Shell Scrollable Checklist UI (auto 2-column on wide terminals)        #
###############################################################################
format_cell() {
	local idx="$1"
	local max_w="$2"
	local pad_right="$3"
	local cursor_idx="$4"
	local plain=""
	local styled=""

	if [ "${ITEM_CHECKED[$idx]}" -eq -1 ]; then
		plain="  ── ${ITEM_LABELS[$idx]} ──"
		if [ $max_w -gt 0 ] && [ ${#plain} -gt $max_w ]; then
			plain="${plain:0:$((max_w - 1))}…"
		fi
		styled="\033[1;36m${plain}\033[0m"
	else
		local label="${ITEM_LABELS[$idx]}"
		local prefix_len=7
		if [ $max_w -gt 0 ] && [ $((prefix_len + ${#label})) -gt $max_w ]; then
			label="${label:0:$((max_w - prefix_len - 1))}…"
		fi
		plain="   [ ] ${label}"
		local box="[ ]"
		if [ "${ITEM_CHECKED[$idx]}" -eq 1 ]; then
			box="\033[32m[x]\033[0m"
		fi
		if [ "$idx" -eq "$cursor_idx" ]; then
			styled=" \033[1;33m>\033[0m ${box} \033[1m${label}\033[0m"
		else
			styled="   ${box} ${label}"
		fi
	fi

	printf '%b' "$styled"
	if [ "$pad_right" -eq 1 ] && [ $max_w -gt ${#plain} ]; then
		printf '%*s' $((max_w - ${#plain})) ""
	fi
}

run_checklist() {
	local total=${#ITEM_IDS[@]}
	local cursor=0
	local scroll_top=0
	local i

	# Start cursor on first selectable item
	while [ $cursor -lt $total ] && [ "${ITEM_CHECKED[$cursor]}" -eq -1 ]; do
		cursor=$((cursor + 1))
	done

	cleanup_tui() {
		printf '\033[?25h\033[?1049l' >/dev/tty
	}
	trap 'cleanup_tui; exit 130' INT TERM

	# Enter alternate screen buffer and hide cursor
	printf '\033[?1049h\033[?25l' >/dev/tty

	while true; do
		local term_lines=24
		local term_cols=80
		local dims
		dims=$(stty size </dev/tty 2>/dev/null)
		if [ -n "$dims" ]; then
			term_lines=${dims%% *}
			term_cols=${dims##* }
		fi

		local two_col=0
		local half=$total
		local num_rows=$total
		local col_width=0
		if [ "$term_cols" -ge 112 ]; then
			two_col=1
			col_width=$((term_cols / 2))
			# Split at the section header closest to the midpoint so no section is cut in half
			local mid=$((total / 2))
			local best_split=$(((total + 1) / 2))
			local best_dist=$total
			for ((i = 1; i < total; i++)); do
				if [ "${ITEM_CHECKED[$i]}" -eq -1 ]; then
					local dist=$((i - mid))
					if [ $dist -lt 0 ]; then
						dist=$((-dist))
					fi
					if [ $dist -lt $best_dist ]; then
						best_dist=$dist
						best_split=$i
					fi
				fi
			done
			half=$best_split
			num_rows=$half
			if [ $((total - half)) -gt $num_rows ]; then
				num_rows=$((total - half))
			fi
		fi

		local view_height=$((term_lines - 4))
		if [ $view_height -lt 5 ]; then
			view_height=5
		fi

		# Determine cursor's visual row
		local cursor_row=$cursor
		if [ $two_col -eq 1 ] && [ $cursor -ge $half ]; then
			cursor_row=$((cursor - half))
		fi

		# Keep cursor's visual row in view
		if [ $cursor_row -lt $scroll_top ]; then
			scroll_top=$cursor_row
			if [ $two_col -eq 0 ] && [ $scroll_top -gt 0 ] && [ "${ITEM_CHECKED[$((scroll_top - 1))]}" -eq -1 ]; then
				scroll_top=$((scroll_top - 1))
			fi
		elif [ $cursor_row -ge $((scroll_top + view_height)) ]; then
			scroll_top=$((cursor_row - view_height + 1))
		fi
		if [ $num_rows -le $view_height ]; then
			scroll_top=0
		fi

		# Count selected items
		local checked_count=0
		local selectable_count=0
		for ((i = 0; i < total; i++)); do
			if [ "${ITEM_CHECKED[$i]}" -ne -1 ]; then
				selectable_count=$((selectable_count + 1))
				if [ "${ITEM_CHECKED[$i]}" -eq 1 ]; then
					checked_count=$((checked_count + 1))
				fi
			fi
		done

		# Render screen
		{
			printf '\033[H\033[2J'
			local nav_hint="↑/↓: move"
			if [ $two_col -eq 1 ]; then
				nav_hint="↑/↓/←/→: move"
			fi
			printf '\033[1mGosh — macOS Setup\033[0m  (%d/%d selected)   \033[2m%s   Space: toggle   a: all   Enter: run   q: quit\033[0m\n' \
				"$checked_count" "$selectable_count" "$nav_hint"
			printf '\033[2m────────────────────────────────────────────────────────────────────────────────\033[0m\n'

			local end=$((scroll_top + view_height))
			if [ $end -gt $num_rows ]; then
				end=$num_rows
			fi

			local r
			for ((r = scroll_top; r < end; r++)); do
				if [ $two_col -eq 1 ]; then
					if [ $r -lt $half ]; then
						format_cell "$r" "$((col_width - 1))" 1 "$cursor"
						printf ' '
					else
						printf '%*s' "$col_width" ""
					fi
					local right_idx=$((r + half))
					if [ $right_idx -lt $total ]; then
						format_cell "$right_idx" "$((term_cols - col_width))" 0 "$cursor"
					fi
					printf '\n'
				else
					format_cell "$r" "$term_cols" 0 "$cursor"
					printf '\n'
				fi
			done

			# Footer scroll indicator
			local scroll_info=""
			if [ $scroll_top -gt 0 ] && [ $end -lt $num_rows ]; then
				scroll_info="↑ more above  ↓ more below"
			elif [ $scroll_top -gt 0 ]; then
				scroll_info="↑ more above"
			elif [ $end -lt $num_rows ]; then
				scroll_info="↓ more below"
			fi
			printf '\033[2m%s\033[0m' "$scroll_info"
		} >/dev/tty

		# Read single keypress
		local key=""
		IFS= read -rsn1 key </dev/tty

		if [ "$key" = $'\x1b' ]; then
			local seq=""
			IFS= read -rsn2 -t 1 seq </dev/tty
			case "$seq" in
				"[A") key="UP" ;;
				"[B") key="DOWN" ;;
				"[C") key="RIGHT" ;;
				"[D") key="LEFT" ;;
			esac
		fi

		case "$key" in
			"UP")
				local prev=$((cursor - 1))
				while [ $prev -ge 0 ] && [ "${ITEM_CHECKED[$prev]}" -eq -1 ]; do
					prev=$((prev - 1))
				done
				if [ $prev -ge 0 ]; then
					cursor=$prev
				fi
				;;
			"DOWN")
				local next=$((cursor + 1))
				while [ $next -lt $total ] && [ "${ITEM_CHECKED[$next]}" -eq -1 ]; do
					next=$((next + 1))
				done
				if [ $next -lt $total ]; then
					cursor=$next
				fi
				;;
			"RIGHT")
				if [ $two_col -eq 1 ] && [ $cursor -lt $half ]; then
					local target=$((cursor + half))
					if [ $target -ge $total ]; then
						target=$((total - 1))
					fi
					while [ $target -lt $total ] && [ "${ITEM_CHECKED[$target]}" -eq -1 ]; do
						target=$((target + 1))
					done
					if [ $target -ge $total ]; then
						target=$((cursor + half - 1))
						while [ $target -ge $half ] && [ "${ITEM_CHECKED[$target]}" -eq -1 ]; do
							target=$((target - 1))
						done
					fi
					if [ $target -ge $half ] && [ $target -lt $total ]; then
						cursor=$target
					fi
				fi
				;;
			"LEFT")
				if [ $two_col -eq 1 ] && [ $cursor -ge $half ]; then
					local target=$((cursor - half))
					if [ $target -ge $half ]; then
						target=$((half - 1))
					fi
					while [ $target -lt $half ] && [ "${ITEM_CHECKED[$target]}" -eq -1 ]; do
						target=$((target + 1))
					done
					if [ $target -ge $half ]; then
						target=$((cursor - half - 1))
						while [ $target -ge 0 ] && [ "${ITEM_CHECKED[$target]}" -eq -1 ]; do
							target=$((target - 1))
						done
					fi
					if [ $target -ge 0 ] && [ $target -lt $half ]; then
						cursor=$target
					fi
				fi
				;;
			" ")
				if [ "${ITEM_CHECKED[$cursor]}" -eq 1 ]; then
					ITEM_CHECKED[$cursor]=0
				else
					ITEM_CHECKED[$cursor]=1
				fi
				;;
			"a"|"A")
				local new_val=1
				if [ $checked_count -eq $selectable_count ]; then
					new_val=0
				fi
				for ((i = 0; i < total; i++)); do
					if [ "${ITEM_CHECKED[$i]}" -ne -1 ]; then
						ITEM_CHECKED[$i]=$new_val
					fi
				done
				;;
			"")
				break
				;;
			"q"|"Q")
				cleanup_tui
				trap - INT TERM
				echo "Aborted."
				exit 0
				;;
		esac
	done

	cleanup_tui
	trap - INT TERM
}

run_checklist

if [ $DRY_RUN -eq 1 ]; then
	echo "Dry run — would apply these changes:"
	for ((i = 0; i < ${#ITEM_IDS[@]}; i++)); do
		if [ "${ITEM_CHECKED[$i]}" -eq 1 ]; then
			echo "  [x] ${ITEM_LABELS[$i]} (${ITEM_IDS[$i]})"
		fi
	done
	exit 0
fi

###############################################################################
# Settings Prompts (only asked if relevant items are selected)                #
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
# Sudo                                                                        #
###############################################################################
echo "Enter admin password if prompted"
sudo -v #-v adds 5 minutes https://www.sudo.ws/man/1.8.13/sudo.man.html

# Keep-alive: update existing `sudo` time stamp until finished
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

###############################################################################
# Homebrew & Apps                                                             #
###############################################################################
BREWFILE_CONTENT=""
is_selected "app_affinity"    && BREWFILE_CONTENT+=$'cask "affinity"\n'
is_selected "app_brave"       && BREWFILE_CONTENT+=$'cask "brave-browser"\n'
is_selected "app_chrome"      && BREWFILE_CONTENT+=$'cask "google-chrome"\n'
is_selected "app_grok_bot"    && BREWFILE_CONTENT+=$'cask "grok-bot"\n'
is_selected "app_t3_code"     && BREWFILE_CONTENT+=$'cask "t3-code"\n'
is_selected "app_tailscale"   && BREWFILE_CONTENT+=$'cask "tailscale-app"\n'
is_selected "app_vscode"      && BREWFILE_CONTENT+=$'cask "visual-studio-code"\n'
is_selected "app_vlc"         && BREWFILE_CONTENT+=$'cask "vlc"\n'
is_selected "app_prime_video" && BREWFILE_CONTENT+=$'mas "Amazon Prime Video", id: 545519333\n'

if is_selected "brew_core" || [ -n "$BREWFILE_CONTENT" ]; then
	which -s brew
	if [[ $? != 0 ]] ; then
		# Install Homebrew
		/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
	else
		echo "Homebrew already installed"
	fi
fi

if [ -n "$BREWFILE_CONTENT" ]; then
	printf '%s' "$BREWFILE_CONTENT" | brew bundle --no-lock --file=-
fi

#https://github.com/mathiasbynens/dotfiles/blob/master/.osx
#https://dotfiles.github.io/
###############################################################################
# General UI/UX                                                               #
###############################################################################
# Close System Preferences panes to avoid overriding this script
osascript -e 'tell application "System Preferences" to quit' 2>/dev/null

if is_selected "ui_battery"; then
	defaults write com.apple.menuextra.battery ShowPercent true
fi

if is_selected "ui_lidwake"; then
	sudo pmset -a lidwake 1
fi

if is_selected "ui_panels"; then
	defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
	defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true
	defaults write NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
	defaults write NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true
fi

if is_selected "ui_printer_quit"; then
	defaults write com.apple.print.PrintingPrefs "Quit When Finished" -bool true
fi

if is_selected "ui_crash_reporter"; then
	defaults write com.apple.CrashReporter DialogType -string "none"
fi

if is_selected "ui_notif_center"; then
	launchctl unload -w /System/Library/LaunchAgents/com.apple.notificationcenterui.plist 2> /dev/null
fi

if is_selected "ui_media_keys"; then
	launchctl unload -w /System/Library/LaunchAgents/com.apple.rcd.plist 2> /dev/null
fi

if is_selected "ui_autocorrect"; then
	defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
	defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
	defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false
	defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
	defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
fi

if is_selected "ui_recent_items"; then
	defaults write -g NSNavRecentPlacesLimit -int 0
fi

if is_selected "ui_input_menu"; then
	defaults write com.apple.TextInputMenu visible -bool false
fi

if is_selected "ui_chime"; then
	# Revert with: sudo nvram StartupMute=%00
	sudo nvram StartupMute=%01
fi

if is_selected "ui_menubar_icons"; then
	# Remove wifi icon (available in bento box)
	defaults write com.apple.controlcenter "NSStatusItem Visible WiFi" -int 0
	# Remove spotlight search icon (use cmd+space)
	defaults write com.apple.controlcenter "NSStatusItem Visible Item-0" -int 0
fi

###############################################################################
# Set a standard user picture from a URL                                      #
###############################################################################
if is_selected "user_picture" && [ -n "$USERPICTURE" ]; then
	sudo curl -fsSL -o "/Library/User Pictures/user_picture.png" "$USERPICTURE"
	user_picture="/Library/User Pictures/user_picture.png"
	if [ -f "$user_picture" ]
	then
		# Remove existing user picture
		sudo -u $USER dscl . delete /Users/$USER jpegphoto
		sudo -u $USER dscl . delete /Users/$USER Picture
		# Set new user picture
		sudo dscl . create /Users/$USER Picture "$user_picture"
	else
		echo "Failed to set:" "$user_picture"
	fi
fi

###############################################################################
# Trackpad, mouse, keyboard, Bluetooth accessories, and input                 #
###############################################################################
if is_selected "trackpad_tap"; then
	defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
	defaults write com.apple.AppleMultitouchTrackpad Clicking -int 1
	defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
	defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
fi

###############################################################################
# Screen                                                                      #
###############################################################################
if is_selected "screen_capture"; then
	defaults write com.apple.screencapture location -string "${HOME}/Desktop"
	defaults write com.apple.screencapture type -string "png"
	defaults write com.apple.screencapture disable-shadow -bool true
fi

###############################################################################
# Finder                                                                      #
###############################################################################
if is_selected "finder_home"; then
	defaults write com.apple.finder NewWindowTarget -string "PfLo"
	defaults write com.apple.finder NewWindowTargetPath -string "file://${HOME}/"
fi

if is_selected "finder_quit"; then
	defaults write com.apple.finder QuitMenuItem -bool true
fi

if is_selected "finder_animations"; then
	defaults write com.apple.finder DisableAllAnimations -bool true
fi

if is_selected "finder_extensions"; then
	defaults write NSGlobalDomain AppleShowAllExtensions -bool true
fi

if is_selected "finder_search"; then
	defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"
fi

if is_selected "finder_ext_warning"; then
	defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false
fi

if is_selected "finder_bars"; then
	defaults write com.apple.finder ShowStatusBar -bool true
	defaults write com.apple.finder ShowPathbar -bool true
fi

if is_selected "finder_tags"; then
	defaults write com.apple.finder ShowRecentTags -bool false
fi

if is_selected "finder_dsstore"; then
	defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
	defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true
fi

if is_selected "finder_column_view"; then
	defaults write com.apple.finder FXPreferredViewStyle -string "clmv"
fi

if is_selected "finder_sidebar"; then
	defaults write com.apple.sidebarlists systemitems -dict-add ShowEjectables -bool true
	defaults write com.apple.sidebarlists systemitems -dict-add ShowHardDisks -bool false
	defaults write com.apple.sidebarlists systemitems -dict-add ShowRemovable -bool false
	defaults write com.apple.sidebarlists systemitems -dict-add ShowServers -bool true
fi

if is_selected "finder_trash_warn"; then
	defaults write com.apple.finder WarnOnEmptyTrash -bool false
fi

if is_selected "finder_getinfo"; then
	defaults write com.apple.finder FXInfoPanesExpanded -dict \
		General -bool true \
		OpenWith -bool true \
		Privileges -bool true
fi

if is_selected "finder_volumes"; then
	sudo chflags nohidden /Volumes
fi

###############################################################################
# Dock, Dashboard, and hot corners                                            #
###############################################################################
if is_selected "dock_size"; then
	defaults write com.apple.dock tilesize -int 36
fi

if is_selected "dock_wipe"; then
	defaults write com.apple.dock persistent-apps -array
fi

if is_selected "dock_dashboard"; then
	defaults write com.apple.dashboard mcx-disabled -bool true
	defaults write com.apple.dock dashboard-in-overlay -bool true
fi

if is_selected "dock_mru_spaces"; then
	defaults write com.apple.dock mru-spaces -bool false
fi

if is_selected "dock_autohide"; then
	defaults write com.apple.dock autohide-delay -float 0
	defaults write com.apple.dock autohide -bool true
fi

if is_selected "dock_recents"; then
	defaults write com.apple.dock show-recents -bool false
fi

if is_selected "dock_launchpad"; then
	defaults write com.apple.dock showLaunchpadGestureEnabled -int 0
	find "${HOME}/Library/Application Support/Dock" -name "*-*.db" -maxdepth 1 -delete
fi

###############################################################################
# Time Machine                                                                #
###############################################################################
if is_selected "tm_no_prompt"; then
	defaults write com.apple.TimeMachine DoNotOfferNewDisksForBackup -bool true
fi

if is_selected "tm_disable_local"; then
	sudo tmutil disablelocal
	sudo tmutil disable #big sur
fi

###############################################################################
# Photos                                                                      #
###############################################################################
if is_selected "photos_no_hotplug"; then
	defaults -currentHost write com.apple.ImageCapture disableHotPlug -bool true
fi

###############################################################################
# Google Chrome                                                               #
###############################################################################
if is_selected "chrome_print"; then
	defaults write com.google.Chrome PMPrintingExpandedStateForPrint2 -bool true
fi

###############################################################################
# Security                                                                    #
###############################################################################
if is_selected "sec_quarantine"; then
	defaults write com.apple.LaunchServices LSQuarantine -bool false
fi

if is_selected "sec_hipaa"; then
	/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/hipaacert/macos-hipaa/master/comply.sh)"
fi

if is_selected "sec_lostfound" && ( [ -n "$FULLNAME" ] || [ -n "$PHONE" ] || [ -n "$EMAIL" ] ); then
	sudo defaults write /Library/Preferences/com.apple.loginwindow LoginwindowText "${LOSTFOUNDTEXT}"
fi
