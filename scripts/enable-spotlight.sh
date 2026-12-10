#!/bin/zsh
# Restores Spotlight's shortcut and indexing.
set -euo pipefail
for id in 64 65; do
  mods=1048576; [[ $id == 65 ]] && mods=1572864
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add $id \
    "<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>$mods</integer></array><key>type</key><string>standard</string></dict></dict>"
done
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
sudo mdutil -a -i on
echo "Spotlight restored (quit LightSpot first: pkill -x LightSpot)."
