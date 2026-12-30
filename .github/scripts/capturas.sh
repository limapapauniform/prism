#!/bin/bash
# Abre o app com instâncias de exemplo e fotografa cada tela.
set -x
APP="$PWD/install/Prism Glass.app/Contents/MacOS/PrismGlass"
D=/tmp/pg; S="$PWD/shots"; rm -rf $D; mkdir -p $D/instances "$S"
cat > $D/prismlauncher.cfg <<C
[General]
ConfigVersion=1.3
Language=en_US
ApplicationTheme=system
IconTheme=sfsymbols
AutomaticJavaDownload=true
AutomaticJavaSwitch=true
PastebinURL=
SelectedInstance=hypixel
StatusBarVisible=true
C
i=0
for n in "hypixel|Hypixel Performance|creeper" "survival|Survival with friends|grass" "vanilla|26.4.1|diamond" "create|Create|gear" "skyblock|SkyBlock|gold" "teste|A longer instance name here|brick"; do
  IFS='|' read id name icon <<< "$n"
  mkdir -p $D/instances/$id/.minecraft
  printf '[General]\nConfigVersion=1.3\nInstanceType=OneSix\nname=%s\niconKey=%s\n' "$name" "$icon" > $D/instances/$id/instance.cfg
  echo '{"formatVersion":1,"components":[{"uid":"net.minecraft","version":"26.4.1","important":true},{"uid":"net.fabricmc.fabric-loader","version":"0.20.1"}]}' > $D/instances/$id/mmc-pack.json
done
echo '{"formatVersion":"1","groups":{"Servers":{"hidden":false,"instances":["hypixel","skyblock"]},"Modpacks":{"hidden":false,"instances":["create"]}}}' > $D/instances/instgroups.json
key() { osascript -e "tell application \"System Events\" to $1"; sleep "${2:-2}"; }
snap() { screencapture -x "$S/$1.png"; }
osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to false'
ls "$PWD/install/Prism Glass.app/Contents/MacOS" | head -20
"$APP" -d $D > "$S/app.log" 2>&1 &
PID=$!
sleep 12; snap 0_inicio
key 'keystroke return' 6; snap 0_login
key 'key code 53' 2; key 'key code 53' 3; snap 1_principal
key 'keystroke "," using command down' 4; snap 2_ajustes
key 'key code 53' 2
key 'keystroke "n" using command down' 6; snap 3_nova
key 'key code 53' 2
key 'keystroke "i" using command down' 5; snap 4_editar
osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to true'
sleep 3; snap 5_editar_escuro
key 'keystroke "w" using command down' 3; snap 6_principal_escuro
key 'keystroke "," using command down' 4; snap 7_ajustes_escuro
kill $PID; sleep 2
cp ~/Library/Logs/DiagnosticReports/PrismGlass* "$S/" 2>/dev/null
true
