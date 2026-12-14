#!/bin/bash
# =============================================================================
# install.sh - Cinnamon "igualzinho um Mac" para openSUSE Leap 16.1
#
# Aplica todas as configurações essenciais do Cinnamon com visual/macOS:
#   - Painel Mac com os applets Mac Menu e Mac Menu Bar
#   - Launchpad via Cinnamenu (lista, busca e atalho Super)
#   - Spotlight via Super + Espaço
#   - Efeitos de janela no padrão do Cinnamon
#   - Relógio estilo macOS (12 horas), bateria com porcentagem
#   - Wallpaper dinâmico (Monterey / Ventura / Sonoma / WhiteSur dark)
#   - Tela de login LightDM + Slick Greeter (fundo Monterey, Inter 11)
#   - Fontes SF Pro e SF Mono Nerd Font
#   - Swappiness otimizado (10)
#
# Rode como usuário comum. O script pede privilégios de root (pkexec/sudo)
# apenas para copiar arquivos de sistema e instalar fontes.
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USER_HOME="${HOME}"
CONFIGS="${SCRIPT_DIR}/configs"

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------
need_root() {
    if [[ "$EUID" -ne 0 ]]; then
        if command -v pkexec >/dev/null 2>&1; then
            pkexec "$@"
        elif command -v sudo >/dev/null 2>&1; then
            sudo "$@"
        else
            echo "ERRO: este passo precisa de root e nem pkexec nem sudo estao disponíveis." >&2
            exit 1
        fi
    else
        "$@"
    fi
}

echo "============================================================"
echo "  Instalando configuracoes Cinnamon estilo macOS"
echo "============================================================"

# -----------------------------------------------------------------------------
# 1. Pacotes essenciais (openSUSE Leap 16.1 / zypper)
# -----------------------------------------------------------------------------
echo -e "\n==> Verificando pacotes essenciais..."
if command -v zypper >/dev/null 2>&1; then
    ESSENTIAL="cinnamon lightdm lightdm-slick-greeter nemo celluloid pix flatpak xdotool"
    echo "   Pacotes recomendados: ${ESSENTIAL}"
    echo "   Se algum estiver faltando, rode:"
    echo "     sudo zypper install --no-recommends ${ESSENTIAL}"
else
    echo "   zypper nao encontrado; pulando instalacao de pacotes."
fi

# -----------------------------------------------------------------------------
# 2. Applets Mac (precisam existir antes do gsettings que os coloca no painel)
# -----------------------------------------------------------------------------
echo -e "\n==> Instalando os applets Mac Menu..."
bash "${SCRIPT_DIR}/install-applets.sh" --no-restart

# -----------------------------------------------------------------------------
# 3. gsettings (usuario)
# -----------------------------------------------------------------------------
echo -e "\n==> Aplicando gsettings do Cinnamon..."
bash "${CONFIGS}/gsettings.sh"

# -----------------------------------------------------------------------------
# 4. Configuracoes de usuario (cinnamon spices, portal, backgrounds)
# -----------------------------------------------------------------------------
echo -e "\n==> Copiando configuracoes de usuario..."

# Cinnamenu (Launchpad)
CINNAMENU_DEST="${USER_HOME}/.config/cinnamon/spices/Cinnamenu@json"
mkdir -p "${CINNAMENU_DEST}"
cp "${CONFIGS}/cinnamon/Cinnamenu@json/21.json" "${CINNAMENU_DEST}/21.json"
echo "   OK: Cinnamenu@json/21.json"

# Calendario (relogio macOS)
CAL_DEST="${USER_HOME}/.config/cinnamon/spices/calendar@cinnamon.org"
mkdir -p "${CAL_DEST}"
cp "${CONFIGS}/cinnamon/calendar@cinnamon.org/15.json" "${CAL_DEST}/15.json"
echo "   OK: calendar@cinnamon.org/15.json"

# Bateria (porcentagem)
POWER_DEST="${USER_HOME}/.config/cinnamon/spices/power@cinnamon.org"
mkdir -p "${POWER_DEST}"
cp "${CONFIGS}/cinnamon/power@cinnamon.org/power@cinnamon.org.json" "${POWER_DEST}/power@cinnamon.org.json"
echo "   OK: power@cinnamon.org/power@cinnamon.org.json"

# Portal xdg (Flatpak apps usam GTK, nao KDE)
PORTAL_DEST="${USER_HOME}/.config/xdg-desktop-portal"
mkdir -p "${PORTAL_DEST}"
cp "${CONFIGS}/xdg-desktop-portal/portals.conf" "${PORTAL_DEST}/portals.conf"
echo "   OK: xdg-desktop-portal/portals.conf"

# Wallpaper dinâmico
BG_DEST="${USER_HOME}/.local/share/backgrounds"
mkdir -p "${BG_DEST}"
sed "s|__HOME__|${USER_HOME}|g" "${SCRIPT_DIR}/backgrounds/macos-slideshow.xml" \
    > "${BG_DEST}/macos-slideshow.xml"
echo "   OK: backgrounds/macos-slideshow.xml"
for img in Monterey-dark Ventura-dark Sonoma-dark WhiteSur-dark; do
    [ -f "${BG_DEST}/${img}.jpg" ] || \
        echo "   AVISO: falta ${BG_DEST}/${img}.jpg (o slideshow vai pular esse)"
done

# -----------------------------------------------------------------------------
# 5. Configuracoes de sistema (precisam de root)
# -----------------------------------------------------------------------------
echo -e "\n==> Copiando configuracoes de sistema (root)..."

# LightDM + Slick Greeter
need_root bash -c '
    mkdir -p /etc/lightdm
    cp '"${CONFIGS}"'/lightdm/lightdm.conf /etc/lightdm/lightdm.conf
    cp '"${CONFIGS}"'/lightdm/slick-greeter.conf /etc/lightdm/slick-greeter.conf
    echo "   OK: /etc/lightdm/lightdm.conf e slick-greeter.conf"
'
if [[ ! -f /usr/share/backgrounds/Monterey-login.jpg ]]; then
    echo "   AVISO: /usr/share/backgrounds/Monterey-login.jpg ausente; o greeter fica sem fundo."
fi

# sysctl (performance)
need_root bash -c '
    cp '"${CONFIGS}"'/sysctl/99-cinnamon-performance.conf /etc/sysctl.d/99-cinnamon-performance.conf
    sysctl -p /etc/sysctl.d/99-cinnamon-performance.conf >/dev/null 2>&1 || true
    echo "   OK: /etc/sysctl.d/99-cinnamon-performance.conf (vm.swappiness=10)"
'

# -----------------------------------------------------------------------------
# 6. Logo Apple (opcional; nada depende dele)
# -----------------------------------------------------------------------------
echo -e "\n==> Logo Apple..."
if [[ -f "${SCRIPT_DIR}/assets/apple-logo-source.png" ]]; then
    need_root python3 "${SCRIPT_DIR}/scripts/setup-apple-logo.py"
    echo "   OK: logo Apple instalado."
else
    echo "   AVISO: assets/apple-logo-source.png nao encontrado."
    echo "   Coloque sua imagem do logo da Apple em assets/apple-logo-source.png"
    echo "   e rode: pkexec python3 scripts/setup-apple-logo.py"
fi

# -----------------------------------------------------------------------------
# 7. Ajustar heranca de icones WhiteSur (tirar Breeze)
# -----------------------------------------------------------------------------
echo -e "\n==> Ajustando heranca de icones WhiteSur..."
need_root python3 "${SCRIPT_DIR}/scripts/fix-whitesur-icons.py"
echo "   OK: WhiteSur nao herda mais do Breeze."

# -----------------------------------------------------------------------------
# 8. Fontes SF Pro e SF Mono Nerd Font
# -----------------------------------------------------------------------------
echo -e "\n==> Instalando fontes..."

FONT_DIR="${USER_HOME}/.local/share/fonts"
mkdir -p "${FONT_DIR}"

# SF Pro (tentativa de download de espelho conhecido)
if [[ ! -f "${FONT_DIR}/SF-Pro.ttf" ]]; then
    echo "   Baixando SF Pro..."
    if command -v curl >/dev/null 2>&1; then
        curl -L -o "${FONT_DIR}/SF-Pro.zip" \
            "https://github.com/ptrv/SF-Pro-Fonts/archive/refs/heads/main.zip" 2>/dev/null || true
        if [[ -f "${FONT_DIR}/SF-Pro.zip" && -s "${FONT_DIR}/SF-Pro.zip" ]]; then
            unzip -o -j "${FONT_DIR}/SF-Pro.zip" "*.ttf" -d "${FONT_DIR}" 2>/dev/null || true
            rm -f "${FONT_DIR}/SF-Pro.zip"
        fi
    fi
fi

# SF Mono Nerd Font (do repositorio nerd-fonts)
if [[ ! -f "${FONT_DIR}/SFMonoNerdFont.ttf" ]]; then
    echo "   Baixando SF Mono Nerd Font..."
    if command -v curl >/dev/null 2>&1; then
        curl -L -o "${FONT_DIR}/SFMonoNerdFont.zip" \
            "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.2.1/SFMono.zip" 2>/dev/null || true
        if [[ -f "${FONT_DIR}/SFMonoNerdFont.zip" && -s "${FONT_DIR}/SFMonoNerdFont.zip" ]]; then
            unzip -o "${FONT_DIR}/SFMonoNerdFont.zip" -d "${FONT_DIR}/SFMonoNerdFont" 2>/dev/null || true
            rm -f "${FONT_DIR}/SFMonoNerdFont.zip"
        fi
    fi
fi

if [[ -d "${FONT_DIR}" ]]; then
    fc-cache -fv "${FONT_DIR}" >/dev/null 2>&1 || true
    echo "   OK: fontes instaladas em ${FONT_DIR}"
else
    echo "   AVISO: nao foi possível baixar fontes automaticamente."
    echo "   Baixe manualmente SF Pro e SF Mono Nerd Font para ${FONT_DIR}"
fi

# -----------------------------------------------------------------------------
# 9. Sessão padrão e display manager
# -----------------------------------------------------------------------------
echo -e "\n==> Confirmando LightDM como display manager..."
if command -v update-alternatives >/dev/null 2>&1; then
    need_root update-alternatives --set default-displaymanager /usr/lib/X11/displaymanagers/lightdm 2>/dev/null || true
fi
echo "   OK: display manager = $(readlink -f /etc/alternatives/default-displaymanager 2>/dev/null || echo desconhecido)"

# -----------------------------------------------------------------------------
# 10. LibreOffice com o tema do Cinnamon (GTK3)
# -----------------------------------------------------------------------------
echo -e "\n==> Integrando LibreOffice ao tema do Cinnamon..."
if command -v libreoffice >/dev/null 2>&1; then
    bash "${SCRIPT_DIR}/scripts/fix-libreoffice-gtk3.sh"
else
    echo "   LibreOffice nao instalado; pulando."
fi

# -----------------------------------------------------------------------------
# 11. Tema dos apps Qt (GTK3)
#    Mantido enquanto qt5ct/qt6ct existirem; sai junto com os pacotes Qt.
# -----------------------------------------------------------------------------
echo -e "\n==> Unificando o tema dos apps Qt..."
mkdir -p "${USER_HOME}/.config/environment.d"
cp "${CONFIGS}/qt/qt.conf" "${USER_HOME}/.config/environment.d/qt.conf"
need_root install -m 644 "${CONFIGS}/qt/zz-qt-theme.sh" /etc/profile.d/zz-qt-theme.sh
echo "   OK: Qt5 e Qt6 seguem o tema GTK (WhiteSur-Dark)."

# -----------------------------------------------------------------------------
# 12. Reiniciar Cinnamon
# -----------------------------------------------------------------------------
echo -e "\n==> Reiniciando o Cinnamon para aplicar..."
dbus-send --session --print-reply --dest=org.Cinnamon /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:true >/dev/null 2>&1 || true

echo ""
echo "============================================================"
echo "  Instalacao concluida!"
echo "============================================================"
echo ""
echo "Próximos passos:"
echo "  1. Reinicie o computador para validar o LightDM."
echo "  2. Se o LightDM falhar, use Ctrl+Alt+F2, faça login e verifique:"
echo "     systemctl status lightdm"
echo "     sudo journalctl -u lightdm -b"
echo "  3. Atalho do Launchpad/Spotlight: Super + Espaço"
echo ""
