#!/bin/zsh
# Frees Cmd+Space from Spotlight and turns off Spotlight indexing.
# Undo with ./enable-spotlight.sh
set -euo pipefail

# 1. Spotlight shortcut (symbolic hotkey 64 = Cmd+Space, 65 = Cmd+Opt+Space Finder search)
for id in 64 65; do
  mods=1048576; [[ $id == 65 ]] && mods=1572864
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add $id \
    "<dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>$mods</integer></array><key>type</key><string>standard</string></dict></dict>"
done
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
echo "Spotlight shortcut disabled."

# 2. Indexing off on all volumes (asks for your password)
sudo mdutil -a -i off
echo "Spotlight indexing disabled. If Cmd+Space still opens Spotlight, log out and back in."
