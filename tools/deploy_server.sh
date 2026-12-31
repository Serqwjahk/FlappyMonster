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
# NO lleva ninguna clave dentro: usa tu ssh tal cual (el host de ~/.ssh/config). La passphrase de la llave sale,
# por este orden, de: un ssh-agent con la llave cargada · el archivo FM_SSH_PASSFILE (~/.ssh/id_rsa_pass, solo tuyo:
# chmod 600; lo lee ssh a través de SSH_ASKPASS, nunca se escribe ni se muestra) · el teclado · sin terminal (lo lanza
#   un agente), una VENTANA de tu escritorio (ksshaskpass o ssh-askpass): la escribes tú y solo la ve ssh.
# Si ya tienes una conexión compartida abierta (ssh -M -S ~/.ssh/cm-djvemo …), va por ella y no pide nada.
#
# Ajustes (variables de entorno):
#   FM_SSH_HOST    host de ssh                     (el primero de estos que esté en tu ~/.ssh/config: dj-vera-server,
#                                                   djvemo-server; cada PC lo tiene con un nombre)
#   FM_SSH_CONTROL conexión compartida ya abierta  (~/.ssh/cm-djvemo)
#   FM_SERVER_DIR  carpeta del repo en el servidor (~/FlappyMonsterOnLain)
#   FM_SERVICE     el servicio de systemd          (flappy-server)
#   FM_BRANCH      rama                            (master)
set -euo pipefail

HOST="${FM_SSH_HOST:-}"
if [ -z "$HOST" ]; then
    HOST=dj-vera-server
    for h in dj-vera-server djvemo-server; do
        if grep -qiE "^[[:space:]]*host[[:space:]](.*[[:space:]])?$h([[:space:]]|\$)" "$HOME/.ssh/config" 2>/dev/null; then HOST="$h"; break; fi
    done
fi
DIR="${FM_SERVER_DIR:-FlappyMonsterOnLain}"
SERVICE="${FM_SERVICE:-flappy-server}"
LOG=flappy.log
BRANCH="${FM_BRANCH:-master}"
PORT=22122
MODE="${1:-deploy}"

# Sin agente y con el archivo de la passphrase: ssh se la pide a un ayudante que solo lee ese archivo
PASSFILE="${FM_SSH_PASSFILE:-$HOME/.ssh/id_rsa_pass}"
ASKPASS=""
if ! ssh-add -l >/dev/null 2>&1 && [ -r "$PASSFILE" ]; then
    ASKPASS="$(mktemp)"
    trap 'rm -f "$ASKPASS"' EXIT
    printf '#!/bin/sh\nexec cat "%s"\n' "$PASSFILE" > "$ASKPASS"
    chmod 700 "$ASKPASS"
    export SSH_ASKPASS="$ASKPASS" SSH_ASKPASS_REQUIRE=force
fi

# Una conexión compartida que ya esté viva: por ella, sin pedir nada
SSH_OPTS=(-o ConnectTimeout=15)
CONTROL="${FM_SSH_CONTROL:-$HOME/.ssh/cm-djvemo}"
if [ -S "$CONTROL" ] && ssh -S "$CONTROL" -O check "$HOST" >/dev/null 2>&1; then
    SSH_OPTS+=(-o ControlMaster=no -o "ControlPath=$CONTROL")
# Sin terminal donde escribirla y con escritorio: la pide una ventana
elif [ -z "$ASKPASS" ] && [ ! -t 0 ] && [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
    for a in ksshaskpass ssh-askpass; do
        if command -v "$a" >/dev/null; then
            SSH_ASKPASS="$(command -v "$a")"; export SSH_ASKPASS SSH_ASKPASS_REQUIRE=force; break
        fi
    done
fi

# (lo que se ejecuta ALLÍ; las variables de arriba viajan como argumentos, sin comillas raras)
remote() {
    # (ssh junta los argumentos en UNA línea: van entrecomillados con %q, o "love server --headless" llegaba partido)
    ssh "${SSH_OPTS[@]}" "$HOST" "bash -s -- $(printf '%q ' "$MODE" "$DIR" "$SERVICE" "$LOG" "$BRANCH" "$PORT")" <<'REMOTE'
set -euo pipefail
MODE="$1"; DIR="$2"; SERVICE="$3"; LOG="$4"; BRANCH="$5"; PORT="$6"
cd "$HOME/$DIR" 2>/dev/null || cd "$DIR"

status() {
    echo "  versión:  $(cat version.txt 2>/dev/null || echo '?')   commit: $(git log --oneline -1 | cut -c1-70)"
    echo "  servicio: $SERVICE $(systemctl --user is-active "$SERVICE" 2>/dev/null || true) ($(systemctl --user is-enabled "$SERVICE" 2>/dev/null || true))"
    echo "  proceso:  $(pgrep -af 'love.*server' | grep -v 'bash -s' | head -1 || true)"
    echo "  puerto:   $(ss -lunH 2>/dev/null | grep -c ":$PORT " || true) escuchando en $PORT/udp"
}

echo "== servidor: $(hostname) · $(pwd)"
echo "-- antes"
status
[ "$MODE" = "--status" ] && exit 0

# Cambios a mano en el servidor: no se pisan (el pull es solo hacia delante y falla si chocan)
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    echo "!! hay cambios locales sin guardar en el servidor:"; git status --short --untracked-files=no | head -10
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
git fetch --quiet origin "$BRANCH"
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
