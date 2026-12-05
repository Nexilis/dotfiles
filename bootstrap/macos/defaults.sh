#!/usr/bin/env bash
# macOS system settings written with `defaults`. Idempotent: every write sets
# the same value again.
set -uo pipefail

if [ "$(uname -s)" != Darwin ]; then
  echo "defaults.sh is macOS only" >&2
  exit 1
fi

# Hidden files: always visible in Finder and in Open/Save dialogs. Finder picks
# its own key up on restart; other apps read the global key only at launch, so
# they need a logout or restart.
defaults write -g AppleShowAllFiles -bool true
defaults write com.apple.finder AppleShowAllFiles -bool true

# Hammerspoon reads ~/.hammerspoon/init.lua unless told otherwise; the config is
# linked to ~/.config/hammerspoon. Read at launch, so relaunch Hammerspoon.
defaults write org.hammerspoon.Hammerspoon MJConfigFile "~/.config/hammerspoon/init.lua"

# Spotlight: the array is the full list of enabled search categories; anything
# left out is off. The Privacy list (folders kept out of the index) lives in a
# root-only file under /System/Volumes/Data/.Spotlight-V100 and is not set here.
defaults write com.apple.Spotlight EnabledPreferenceRules -array \
  "Custom.relatedContents" \
  "System.files" \
  "System.folders" \
  "System.iphoneApps"

# Not running is fine; launchd starts Finder and Spotlight again on their own.
killall Finder 2>/dev/null || true
killall Spotlight 2>/dev/null || true
