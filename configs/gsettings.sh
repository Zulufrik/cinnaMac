#!/bin/bash
# Aplica todos os gsettings do Cinnamon estilo macOS.
# Rode como usuário comum (não precisa de root).
set -e

echo "==> Aplicando gsettings do Cinnamon..."

# --- Painel e applets ---
gsettings set org.cinnamon panels-height "['1:26']"
gsettings set org.cinnamon panels-enabled "['1:0:top']"
gsettings set org.cinnamon enabled-applets "['panel1:left:0:macapplemenu@zulufrik:1', 'panel1:left:1:macmenubar@zulufrik:2', 'panel1:right:1:Cinnamenu@json:21', 'panel1:right:3:systray@cinnamon.org:3', 'panel1:right:4:network@cinnamon.org:10', 'panel1:right:5:sound@cinnamon.org:11', 'panel1:right:6:power@cinnamon.org:12', 'panel1:right:7:calendar@cinnamon.org:15', 'panel1:right:8:keyboard@cinnamon.org:29']"

# --- Tema e aparência ---
gsettings set org.cinnamon.theme name "WhiteSur-Dark-Cinnamon"
gsettings set org.cinnamon.desktop.interface gtk-theme "WhiteSur-Dark"
gsettings set org.cinnamon.desktop.interface icon-theme "WhiteSur-dark"
gsettings set org.cinnamon.desktop.interface cursor-theme "macOS-Monterey"
gsettings set org.cinnamon.desktop.wm.preferences titlebar-font "SF Pro weight=590 11"
gsettings set org.cinnamon.desktop.interface font-name "SF Pro 11"
gsettings set org.cinnamon.desktop.wm.preferences button-layout "close,minimize,maximize:"

# --- Efeitos de janela (o estado atual da máquina) ---
gsettings set org.cinnamon desktop-effects true
gsettings set org.cinnamon desktop-effects-minimize "fly"
gsettings set org.cinnamon desktop-effects-map "fly"
gsettings set org.cinnamon desktop-effects-close "traditional"
gsettings set org.cinnamon desktop-effects-change-size true
gsettings set org.cinnamon desktop-effects-workspace true
gsettings set org.cinnamon desktop-effects-on-menus true
gsettings set org.cinnamon desktop-effects-on-dialogs true
gsettings set org.cinnamon startup-animation true
gsettings set org.cinnamon window-effect-speed 0

# --- Animações GTK ---
gsettings set org.cinnamon.desktop.interface enable-animations true

# --- Wallpaper dinâmico (slideshow macOS) ---
gsettings set org.cinnamon.desktop.background picture-uri "file://${HOME}/.local/share/backgrounds/macos-slideshow.xml"
gsettings set org.cinnamon.desktop.background picture-options "zoom"

# --- Cinnamenu (Launchpad) via gsettings não é suficiente;
#   o applet lê o JSON de spices. Veja configs/cinnamon/Cinnamenu@json/21.json

# --- Bateria: mostrar porcentagem ---
# Feito via JSON do power applet (configs/cinnamon/power@cinnamon.org/power@cinnamon.org.json)

echo "==> gsettings aplicados com sucesso."
