#!/usr/bin/env bash
# install-applets.sh — install (or remove) the two Mac Menu applets for the current user.
#
#   bash install-applets.sh              install / upgrade both applets
#   bash install-applets.sh --uninstall  remove both applets (moved to a backup folder)
#   bash install-applets.sh --dry-run    show what would happen, change nothing
#   bash install-applets.sh --no-restart do not restart Cinnamon afterwards
#
# No root needed. Never run this with sudo: it would install into /root.

set -euo pipefail

APPLETS=(macapplemenu@zulufrik macmenubar@zulufrik)
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
TARGET="$DATA_HOME/cinnamon/applets"
BACKUP_ROOT="$DATA_HOME/cinnamon-applets-backup"
STAMP=$(date +%Y%m%d-%H%M%S)

MODE=install
DRY_RUN=0
NO_RESTART=0

say()  { printf '%s\n' "$*"; }
warn() { printf 'aviso: %s\n' "$*" >&2; }
die()  { printf 'erro: %s\n' "$*" >&2; exit 1; }

run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '  [dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

usage() {
    cat <<'EOF'
Uso: bash install-applets.sh [opções]

  (sem opções)     instala / atualiza os dois applets
  -u, --uninstall  remove os dois applets (movidos para uma pasta de backup)
  -n, --dry-run    mostra o que faria, sem alterar nada
      --no-restart não reinicia o Cinnamon no final
      --help       mostra esta ajuda
EOF
    exit 0
}

for arg in "$@"; do
    case "$arg" in
        -u|--uninstall) MODE=uninstall ;;
        -n|--dry-run)   DRY_RUN=1 ;;
        --no-restart)   NO_RESTART=1 ;;
        -h|--help)      usage ;;
        *)              die "opção desconhecida: $arg (use --help)" ;;
    esac
done

if [ "$(id -u)" -eq 0 ]; then
    die "não rode como root. Instale como o seu usuário, sem sudo."
fi
[ -n "${HOME:-}" ] || die "HOME não definido."

case "${XDG_CURRENT_DESKTOP:-}" in
    *Cinnamon*) ;;
    *) warn "sessão atual não parece ser Cinnamon (XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-vazio})." ;;
esac

if command -v cinnamon >/dev/null 2>&1; then
    ver=$(cinnamon --version 2>/dev/null | awk '{print $2}' || true)
    case "$ver" in
        6.4*) ;;
        "")   warn "não consegui ler a versão do Cinnamon." ;;
        *)    warn "testado apenas com Cinnamon 6.4; você tem $ver." ;;
    esac
fi

# The repository keeps each applet in the Cinnamon Spices layout
# (<uuid>/files/<uuid>/); a flat <uuid>/ folder still works too.
applet_dir() {
    if [ -d "$SCRIPT_DIR/$1/files/$1" ]; then
        printf '%s\n' "$SCRIPT_DIR/$1/files/$1"
    else
        printf '%s\n' "$SCRIPT_DIR/$1"
    fi
}

check_sources() {
    for uuid in "${APPLETS[@]}"; do
        src=$(applet_dir "$uuid")
        [ -f "$src/applet.js" ]     || die "arquivo ausente: $src/applet.js"
        [ -f "$src/metadata.json" ] || die "arquivo ausente: $src/metadata.json"
        declared=$(sed -n 's/.*"uuid"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$src/metadata.json")
        [ "$declared" = "$uuid" ]   || die "UUID em $src/metadata.json é '$declared', esperado '$uuid'"
        if command -v node >/dev/null 2>&1; then
            node --check "$src/applet.js" >/dev/null 2>&1 \
                || die "erro de sintaxe em $src/applet.js"
        fi
    done
}

unique_backup_dir() {
    base="$BACKUP_ROOT/$STAMP"
    dir="$base"
    n=2
    while [ -e "$dir" ]; do
        dir="$base-$n"
        n=$((n + 1))
    done
    printf '%s\n' "$dir"
}

do_install() {
    check_sources
    say "Destino: $TARGET"
    run mkdir -p "$TARGET"
    bk=$(unique_backup_dir)

    for uuid in "${APPLETS[@]}"; do
        src=$(applet_dir "$uuid")
        if [ -e "$TARGET/$uuid" ]; then
            say "  backup: $TARGET/$uuid -> $bk/$uuid"
            run mkdir -p "$bk"
            run mv "$TARGET/$uuid" "$bk/$uuid"
        fi
        say "  install: $uuid"
        run cp -R "$src" "$TARGET/$uuid"
    done

    say ""
    say "Pronto. Para usar: Configurações do Cinnamon -> Applets e adicione"
    say "'Mac Menu' e 'Mac Menu Bar' ao painel."
}

do_uninstall() {
    removed=0
    bk=$(unique_backup_dir)
    for uuid in "${APPLETS[@]}"; do
        if [ -e "$TARGET/$uuid" ]; then
            say "  remove: $TARGET/$uuid"
            run mkdir -p "$bk"
            run mv "$TARGET/$uuid" "$bk/$uuid"
            removed=1
        else
            say "  ausente: $TARGET/$uuid"
        fi
    done
    [ "$removed" -eq 1 ] && say "Removido. Backup em: $bk"
    return 0
}

restart_cinnamon() {
    [ "$NO_RESTART" -eq 1 ] && { say "Cinnamon não reiniciado (--no-restart)."; return 0; }
    [ "$DRY_RUN" -eq 1 ]    && return 0

    if command -v dbus-send >/dev/null 2>&1 && \
       dbus-send --session --type=method_call \
           --dest=org.Cinnamon.LookingGlass /org/Cinnamon/LookingGlass \
           org.Cinnamon.LookingGlass.Eval "string:global.reexec_self()" >/dev/null 2>&1; then
        say "Cinnamon reiniciado."
    else
        warn "não consegui reiniciar o Cinnamon. Use Ctrl+Alt+Esc ou saia e entre de novo."
    fi
}

if [ "$MODE" = uninstall ]; then
    do_uninstall
else
    do_install
fi

restart_cinnamon
