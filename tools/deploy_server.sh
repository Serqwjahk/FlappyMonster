#!/usr/bin/env bash
# tools/deploy_server.sh — PONE AL DÍA EL SERVIDOR del juego después de un push a master:
#   entra por ssh, para el servicio donde corre, hace git pull y lo vuelve a arrancar.
#   Desde 2026-12-14 el servidor es un servicio de usuario de systemd («flappy-server»: ~/.config/systemd/user/
#   flappy-server.service, love server --headless desde la raíz del repo, salida a ~/flappy.log, se reinicia si se cae y
#   arranca solo al encender la máquina); antes iba en una screen que no sobrevivía a un corte de luz.
#
#   tools/deploy_server.sh            actualiza y reinicia
#   tools/deploy_server.sh --status   solo mira: versión, commit, servicio, proceso y puerto (no toca nada)
#
# ANTES de parar nada mira que el servidor tenga su LLAVE y que sea una de las que acepta el juego que se va a poner
# (docs/architecture/secure-connection.md): si no, el nuevo no arrancaría; se queda todo como estaba.
#
# NO lleva ninguna clave dentro: usa tu ssh tal cual (el host de ~/.ssh/config; de dónde sale la passphrase, la ventana que la
# pide sin terminal y la conexión compartida: tools/lib/ssh_pass.sh).
#
# Ajustes (variables de entorno):
#   FM_SSH_HOST    host de ssh                     (el primero de estos que esté en tu ~/.ssh/config: dj-vera-server,
#                                                   djvemo-server; cada PC lo tiene con un nombre)
#   FM_SSH_CONTROL conexión compartida ya abierta  (~/.ssh/cm-djvemo)
#   FM_SERVER_DIR  carpeta del repo en el servidor (~/FlappyMonsterOnLain)
#   FM_SERVICE     el servicio de systemd          (flappy-server)
#   FM_BRANCH      rama                            (master)
#   FM_ALLOW_LUA=1 deja arrancar un servidor sin libsodium (el cifrado en Lua: lento, y su llave menos protegida)
set -euo pipefail

DIR="${FM_SERVER_DIR:-FlappyMonsterOnLain}"
SERVICE="${FM_SERVICE:-flappy-server}"
LOG=flappy.log
BRANCH="${FM_BRANCH:-master}"
PORT=22122
MODE="${1:-deploy}"

. "$(dirname "$0")/lib/ssh_pass.sh"

# (lo que se ejecuta ALLÍ; las variables de arriba viajan como argumentos, sin comillas raras)
remote() {
    # (ssh junta los argumentos en UNA línea: van entrecomillados con %q, o "love server --headless" llegaba partido)
    ssh "${SSH_OPTS[@]}" "$HOST" "bash -s -- $(printf '%q ' "$MODE" "$DIR" "$SERVICE" "$LOG" "$BRANCH" "$PORT" "${FM_ALLOW_LUA:-0}")" <<'REMOTE'
set -euo pipefail
MODE="$1"; DIR="$2"; SERVICE="$3"; LOG="$4"; BRANCH="$5"; PORT="$6"; ALLOW_LUA="$7"
cd "$HOME/$DIR" 2>/dev/null || cd "$DIR"

status() {
    echo "  versión:  $(cat version.txt 2>/dev/null || echo '?')   commit: $(git log --oneline -1 | cut -c1-70)"
    echo "  servicio: $SERVICE $(systemctl --user is-active "$SERVICE" 2>/dev/null || true) ($(systemctl --user is-enabled "$SERVICE" 2>/dev/null || true))"
    echo "  proceso:  $(pgrep -af 'love.*server' | grep -v 'bash -s' | head -1 || true)"
    echo "  puerto:   $(ss -lunH 2>/dev/null | grep -c ":$PORT " || true) escuchando en $PORT/udp"
    if [ -f "$HOME/.config/flappy-server/noise.key" ]; then
        echo "  cifrado:  $(grep -a 'Cifrado:' "$HOME/$LOG" 2>/dev/null | tail -1 | sed 's/.*Cifrado: //' | grep . || echo 'con llave (aún sin arrancar)')"
    else echo "  cifrado:  sin llave"; fi
}

echo "== servidor: $(hostname) · $(pwd)"
echo "-- antes"
status
[ "$MODE" = "--status" ] && exit 0

# Cambios a mano en el servidor: no se pisan (el pull es solo hacia delante y falla si chocan)
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    echo "!! hay cambios locales sin guardar en el servidor:"; git status --short --untracked-files=no | head -10
fi

# 0. la llave, con el código que se va a poner (en una carpeta aparte: lo que corre no se toca)
git fetch --quiet origin "$BRANCH"
if git cat-file -e "origin/$BRANCH:server/srv/secure.lua" 2>/dev/null; then
    T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
    git archive "origin/$BRANCH" server src/network/secure | tar xf - -C "$T"
    said=$(timeout 30 love "$T/server" --pubkey 2>&1 || true)
    which=$(printf '%s\n' "$said" | sed -n 's/^del juego //p')
    case "$which" in
        MAIN|SPARE)
            how=$(printf '%s\n' "$said" | sed -n 's/^cifrado //p')
            echo "-- llave: $which · cifrado $how"
            if [ "$how" != nativo ] && [ "$ALLOW_LUA" != 1 ]; then
                echo "!! el servidor no tiene libsodium (o no funciona): instálalo allí con  sudo apt install libsodium23"
                echo "   (o, a sabiendas: FM_ALLOW_LUA=1 tools/deploy_server.sh). No se toca nada"; exit 1
            fi ;;
        ninguna) echo "!! la llave del servidor no es ninguna de las que acepta el juego (ServerKeys.lua): no se toca nada"; exit 1 ;;
        *) echo "!! el servidor no tiene su llave: hazla con tools/server_key.sh. No se toca nada"; printf '%s\n' "$said" | tail -3; exit 1 ;;
    esac
fi

# 1. parar el servicio y esperar a que suelte el puerto
echo "-- parando $SERVICE"
systemctl --user stop "$SERVICE" || true
for _ in $(seq 1 20); do
    ss -lunH 2>/dev/null | grep -q ":$PORT " || break
    sleep 0.5
done
if ss -lunH 2>/dev/null | grep -q ":$PORT "; then
    echo "!! el puerto $PORT sigue ocupado (¿otro servidor fuera del servicio?): no se arranca otro"; pgrep -af 'love.*server' || true
    exit 1
fi

# 2. al día
echo "-- git pull ($BRANCH)"
git pull --ff-only --quiet origin "$BRANCH"

# 3. otra vez en marcha (el servicio arranca desde la raíz del repo: el servidor necesita git para publicar las actualizaciones)
echo "-- arrancando $SERVICE"
systemctl --user start "$SERVICE"
L="$HOME/$LOG"
for _ in $(seq 1 20); do
    ss -lunH 2>/dev/null | grep -q ":$PORT " && break
    sleep 0.5
done
echo "-- después"
status
if ! ss -lunH 2>/dev/null | grep -q ":$PORT "; then
    echo "!! no ha quedado escuchando en $PORT: mira el registro"; tail -15 "$L" 2>/dev/null || true
    exit 1
fi
echo "OK: servidor al día y corriendo"
REMOTE
}

remote
