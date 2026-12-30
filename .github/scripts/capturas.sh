#!/bin/bash
# Abre o app com instâncias de exemplo e fotografa cada tela.
set -x
APP="$PWD/install/Prism Glass.app/Contents/MacOS/PrismGlass"
D=/tmp/pg; S="$PWD/shots"; rm -rf $D; mkdir -p $D/instances "$S"
# as texturas originais vêm do Minecraft baixado da Mojang, como no uso normal
V=$(curl -s https://piston-meta.mojang.com/mc/game/version_manifest_v2.json | python3 -c "import json,sys;print(next(v['url'] for v in json.load(sys.stdin)['versions'] if v['id']=='26.4.1'))")
mkdir -p $D/libraries/com/mojang/minecraft/26.4.1; curl -s -o $D/libraries/com/mojang/minecraft/26.4.1/minecraft-26.4.1-client.jar "$(curl -s $V | python3 -c "import json,sys;print(json.load(sys.stdin)['downloads']['client']['url'])")"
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
for n in "hypixel|Hypixel Performance|hypixel" "survival|Survival with friends|grass" "vanilla|26.4.1|diamond" "create|Create|gear" "skyblock|BedWars|bedwars" "teste|A longer instance name here|brick"; do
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
if command -v cliclick; then
  # cada peça nativa: linha com menu, barra, conta, seta do Launch, botão direito, lista lateral
  cliclick -w 300 c:736,393; sleep 2; snap c1_menu_pasta; key 'key code 53' 1
  cliclick -w 300 c:662,64; sleep 2; snap c2_barra_pastas; key 'key code 53' 1
  cliclick -w 300 c:858,64; sleep 2; snap c3_contas; key 'key code 53' 1
  cliclick -w 300 c:877,241; sleep 2; snap c4_opcoes_launch; key 'key code 53' 1
  cliclick -w 300 c:299,467; sleep 2; snap c5_selecao
  cliclick -w 300 rc:416,167; sleep 2; snap c6_botao_direito; key 'key code 53' 1
  cliclick -w 300 c:184,333; sleep 1; snap c6b_clique_depois
  cliclick -w 300 kd:ctrl c:299,467 ku:ctrl; sleep 1; key 'key code 53' 1; cliclick -w 300 c:416,167; sleep 1
  cliclick -w 300 c:699,64; sleep 4; cliclick -w 300 c:214,156; sleep 2; snap c7_ajustes_aparencia; key 'key code 53' 2
  cliclick -w 300 c:728,329; sleep 4; snap c8_editar_pelo_painel; key 'keystroke "w" using command down' 2
  cliclick -w 300 c:560,560; sleep 1; cliclick -w 300 c:166,116; sleep 1; snap c9_grupo_recolhido; cliclick -w 300 c:190,282; sleep 1; snap c9b_grupo_dois; cliclick -w 300 c:166,116; sleep 1
  cliclick -w 300 dd:911,669 dm:960,690 du:960,690; sleep 2; snap c10_redimensionado
fi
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
