#!/bin/bash
# Gosh — an opinionated macOS setup script.
# Opens a plain-text copy of the commands in TextEdit (or $EDITOR) so you can
# edit, add, comment out (#), or delete anything before running.

DRY_RUN=0
[ "$1" = "--dry-run" ] && DRY_RUN=1

###############################################################################
# Helpers used by the editable plan below                                     #
###############################################################################
set_gravatar_picture() {
	[ -z "$EMAIL" ] && return
	local hash pic="/Library/User Pictures/user_picture.png"
	hash=$(printf '%s' "$EMAIL" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]' | md5 -q)
	sudo curl -fsSL -o "$pic" "https://www.gravatar.com/avatar/${hash}?s=500.jpg" || return
	sudo -u "$USER" dscl . delete "/Users/$USER" jpegphoto
	sudo -u "$USER" dscl . delete "/Users/$USER" Picture
	sudo dscl . create "/Users/$USER" Picture "$pic"
}

set_lostfound_notice() {
	[ -z "$NAME$PHONE$EMAIL" ] && return
	sudo defaults write /Library/Preferences/com.apple.loginwindow LoginwindowText "If found, please contact ${NAME}: ${PHONE}, ${EMAIL}"
}

###############################################################################
# Editable Plan (opens in TextEdit / $EDITOR before running)                  #
###############################################################################
PLAN="$HOME/gosh-plan.sh"
PREEXISTING=0

if [ -f "$PLAN" ]; then
	PREEXISTING=1
	echo "Reopening existing saved plan: $PLAN"
else
	cat <<'EOF' > "$PLAN"
# Gosh — macOS Setup Plan
# Everything below will run on your Mac once you confirm in Terminal.
# Edit, add, comment out (#), or delete anything, then Save (Cmd+S) and close.


# ==============================================================================
# CONTACT INFO (for lost/found login message & Gravatar — leave blank to skip)
# ==============================================================================

NAME=""
PHONE=""
EMAIL=""


# ==============================================================================
# HOMEBREW & APPS
# ==============================================================================

# Install Homebrew (if not already installed)
which -s brew || /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

brew install --cask affinity
brew install --cask brave-browser
brew install --cask google-chrome
brew install --cask grok-bot
brew install --cask t3-code
brew install --cask tailscale-app
brew install --cask visual-studio-code
brew install --cask vlc

brew install mas
mas install 545519333  # Amazon Prime Video


# ==============================================================================
# ACCOUNT & SECURITY
# ==============================================================================

# Set Gravatar user picture (uses EMAIL above)
set_gravatar_picture

# Set lost/found notice on Login Window (uses NAME, PHONE, EMAIL above)
set_lostfound_notice

# Run HIPAA compliance script (hipaacert/macos-hipaa)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/hipaacert/macos-hipaa/master/comply.sh)"

# Disable crash reporter
defaults write com.apple.CrashReporter DialogType -string "none"

# Disable recent items in dialogs
defaults write -g NSNavRecentPlacesLimit -int 0


# ==============================================================================
# IRRITANTS
# ==============================================================================

# Mute startup chime
sudo nvram StartupMute=%01

# Disable autocorrect, auto-caps, double-space period & smart quotes/dashes
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false

# Disable iTunes/Music media keys
launchctl unload -w /System/Library/LaunchAgents/com.apple.rcd.plist 2>/dev/null

# Disable downloaded app ("Are you sure you want to open...") warning
defaults write com.apple.LaunchServices LSQuarantine -bool false

# Disable warning when changing a file extension
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false

# Disable warning before emptying the Trash
defaults write com.apple.finder WarnOnEmptyTrash -bool false

# Disable Time Machine prompts to use new disks
defaults write com.apple.TimeMachine DoNotOfferNewDisksForBackup -bool true

# Stop Photos from auto-opening when devices are plugged in
defaults -currentHost write com.apple.ImageCapture disableHotPlug -bool true

# Auto-quit printer app once print jobs complete
defaults write com.apple.print.PrintingPrefs "Quit When Finished" -bool true

# Skip creating .DS_Store files on network & USB drives
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true


# ==============================================================================
# POWER USER
# ==============================================================================

# Show all filename extensions
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# Show Finder status bar & path bar
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.finder ShowPathbar -bool true

# Show the /Volumes folder
sudo chflags nohidden /Volumes

# Allow quitting Finder via Cmd+Q
defaults write com.apple.finder QuitMenuItem -bool true

# Expand save & print dialogs by default
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true

# Expand Google Chrome print dialog by default
defaults write com.google.Chrome PMPrintingExpandedStateForPrint2 -bool true

# Expand General, Open With & Privileges panes in Get Info
defaults write com.apple.finder FXInfoPanesExpanded -dict General -bool true OpenWith -bool true Privileges -bool true

# Search the current folder by default in Finder
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"

# Disable Finder window & Get Info animations
defaults write com.apple.finder DisableAllAnimations -bool true


# ==============================================================================
# MENU BAR
# ==============================================================================

# Show battery percentage
defaults write com.apple.menuextra.battery ShowPercent true

# Hide WiFi & Spotlight icons
defaults write com.apple.controlcenter "NSStatusItem Visible WiFi" -int 0
defaults write com.apple.controlcenter "NSStatusItem Visible Item-0" -int 0

# Hide language / flag input menu
defaults write com.apple.TextInputMenu visible -bool false

# Disable Notification Center
launchctl unload -w /System/Library/LaunchAgents/com.apple.notificationcenterui.plist 2>/dev/null


# ==============================================================================
# FINDER
# ==============================================================================

# Open new Finder windows in Home folder
defaults write com.apple.finder NewWindowTarget -string "PfLo"
defaults write com.apple.finder NewWindowTargetPath -string "file://${HOME}/"

# Use column view by default
defaults write com.apple.finder FXPreferredViewStyle -string "clmv"

# Sidebar: show ejectables & servers, hide hard & removable disks
defaults write com.apple.sidebarlists systemitems -dict-add ShowEjectables -bool true
defaults write com.apple.sidebarlists systemitems -dict-add ShowHardDisks -bool false
defaults write com.apple.sidebarlists systemitems -dict-add ShowRemovable -bool false
defaults write com.apple.sidebarlists systemitems -dict-add ShowServers -bool true

# Hide recent color tags
defaults write com.apple.finder ShowRecentTags -bool false


# ==============================================================================
# DOCK & SPACES
# ==============================================================================

# Auto-hide Dock with zero delay
defaults write com.apple.dock autohide-delay -float 0
defaults write com.apple.dock autohide -bool true

# Set Dock icon size to 36px
defaults write com.apple.dock tilesize -int 36

# Clear all default app icons from Dock
defaults write com.apple.dock persistent-apps -array

# Hide recent apps in Dock
defaults write com.apple.dock show-recents -bool false

# Disable Dashboard
defaults write com.apple.dashboard mcx-disabled -bool true
defaults write com.apple.dock dashboard-in-overlay -bool true

# Disable Launchpad pinch gesture
defaults write com.apple.dock showLaunchpadGestureEnabled -int 0

# Keep Spaces in fixed order (don't rearrange by recent use)
defaults write com.apple.dock mru-spaces -bool false


# ==============================================================================
# SYSTEM
# ==============================================================================

# Wake Mac when lid opens
sudo pmset -a lidwake 1

# Enable tap to click (user & login screen)
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
defaults write com.apple.AppleMultitouchTrackpad Clicking -int 1
defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

# Save screenshots to Desktop as PNG with no shadow
defaults write com.apple.screencapture location -string "${HOME}/Desktop"
defaults write com.apple.screencapture type -string "png"
defaults write com.apple.screencapture disable-shadow -bool true
EOF
fi

###############################################################################
# Open for Review, Confirm & Run                                              #
###############################################################################
if [ -n "$EDITOR" ]; then
	$EDITOR "$PLAN" </dev/tty >/dev/tty
else
	open -a TextEdit "$PLAN"
	echo "Opened your macOS setup plan in TextEdit."
	echo "Review or edit the commands, save (Cmd+S), and close TextEdit when done."
fi

if [ $DRY_RUN -eq 1 ]; then
	printf 'Show commands to run? [Y/n] '
	read -r confirm </dev/tty
	case "$confirm" in [nN]*) echo "Aborted."; [ $PREEXISTING -eq 0 ] && rm -f "$PLAN"; exit 0 ;; esac
	echo ""
	echo "Dry run — commands that would run:"
	grep -vE '^[[:space:]]*(#|$)' "$PLAN"
	[ $PREEXISTING -eq 0 ] && rm -f "$PLAN"
	exit 0
fi

printf 'Apply these changes? [y/N] '
read -r confirm </dev/tty
case "$confirm" in [yY]*) ;; *) echo "Aborted. Kept plan at $PLAN"; exit 0 ;; esac

echo "Enter admin password if prompted"
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

osascript -e 'tell application "System Preferences" to quit' 2>/dev/null

# shellcheck disable=SC1090
source "$PLAN"

echo ""
printf 'Did everything install properly? Delete the saved plan (%s)? [y/N] ' "$PLAN"
read -r cleanup </dev/tty
case "$cleanup" in
	[yY]*) rm -f "$PLAN"; echo "Deleted $PLAN" ;;
	*) echo "Kept plan at $PLAN" ;;
esac
