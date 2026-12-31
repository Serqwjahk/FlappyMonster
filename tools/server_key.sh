#!/usr/bin/env bash
# tools/server_key.sh — HACE LAS LLAVES DEL SERVIDOR (una vez; docs/architecture/secure-connection.md):
#   MAIN    en el servidor, ~/.config/flappy-server/noise.key: con ella demuestra que es el nuestro
#   SPARE   en este Mac, ~/.config/flappy-server/spare.key: la de repuesto, por si la otra se pierde o se la llevan
#   y una copia de MAIN en este Mac, ~/.config/flappy-server/main.key.enc, CIFRADA con una contraseña que eliges ahora
#   (openssl la pide dos veces; sin ella la copia no sirve: apúntala fuera del Mac).
# Las dos públicas quedan escritas en src/network/secure/ServerKeys.lua. Las secretas no se enseñan nunca, ni pisan otra que ya
# esté: se puede lanzar otra vez, y solo hace lo que falte. No para ni arranca el servidor del juego.
#
#   tools/server_key.sh        (pregunta antes de tocar el servidor)
#
# Ajustes: FM_SSH_HOST (dj-vera-server) · FM_SSH_PASSFILE · FM_KEY_PASSFILE, un archivo con la contraseña de la copia en vez
# del teclado · FM_KEYS_FILE, otro ServerKeys.lua (las pruebas: secure_net CASE=guiones)
set -euo pipefail
cd "$(dirname "$0")/.."

HOST="${FM_SSH_HOST:-dj-vera-server}"
KEYS="${FM_KEYS_FILE:-src/network/secure/ServerKeys.lua}"
MINE="$HOME/.config/flappy-server"
SPARE="$MINE/spare.key"
COPY="$MINE/main.key.enc"

echo "Esto hace la llave del servidor en $HOST (si no la tiene) y la de repuesto en este Mac ($SPARE)."
printf '¿Sigo? [s/N] '
read -r answer
case "$answer" in s|S|si|SI|sí|y|Y) ;; *) echo "Nada hecho."; exit 0 ;; esac
. tools/lib/ssh_pass.sh

public_of() { sed -n 's/^publica \([0-9a-f]\{64\}\)$/\1/p'; }

# 1. la de repuesto, aquí
[ -f "$SPARE" ] || love server --genkey "$SPARE" >/dev/null
spare=$(love server --pubkey "$SPARE" | public_of)
[ -n "$spare" ] || { echo "!! no se pudo leer la de repuesto ($SPARE)"; exit 1; }

# 2. la del servidor, allí (con el código de aquí, en una carpeta que se borra: el del servidor puede ser aún el viejo)
main=$(COPYFILE_DISABLE=1 tar cf - server/main.lua server/conf.lua server/srv src/network/secure | ssh -o ConnectTimeout=15 "$HOST" '
    set -e
    umask 077
    T=$(mktemp -d "$HOME/fm_key.XXXXXX"); trap "rm -rf \"$T\"" EXIT
    tar xf - -C "$T"
    K="$HOME/.config/flappy-server/noise.key"
    [ -f "$K" ] || love "$T/server" --genkey "$K" >/dev/null
    love "$T/server" --pubkey "$K"' | public_of)
[ -n "$main" ] || { echo "!! no se pudo hacer o leer la llave en $HOST"; exit 1; }
[ "$main" != "$spare" ] || { echo "!! las dos llaves son la misma"; exit 1; }

# 3. la copia cifrada de la del servidor (nunca pasa por el disco sin cifrar)
if [ ! -f "$COPY" ]; then
    echo "Una contraseña para la copia de la llave (la pide dos veces; apúntala fuera de este Mac):"
    pass=(); [ -n "${FM_KEY_PASSFILE:-}" ] && pass=(-pass "file:$FM_KEY_PASSFILE")
    umask 077
    if ! ssh -n -o ConnectTimeout=15 "$HOST" 'cat "$HOME/.config/flappy-server/noise.key"' \
        | openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -salt ${pass[@]+"${pass[@]}"} -out "$COPY.tmp"; then
        rm -f "$COPY.tmp"; echo "!! no se pudo guardar la copia: vuelve a lanzarlo"; exit 1
    fi
    mv "$COPY.tmp" "$COPY"
fi

# 4. las públicas, en el juego (sin pisar otras)
put() {   # nombre, pública
    if grep -q "^ *$1 *= *nil," "$KEYS"; then
        sed "s/^\( *$1 *= *\)nil,/\1hex('$2'),/" "$KEYS" > "$KEYS.tmp" && mv "$KEYS.tmp" "$KEYS"
    elif ! grep -q "^ *$1 *= *hex('$2')," "$KEYS"; then
        echo "!! $KEYS ya tiene otra $1: no se toca. La que hay ahora es $2"; exit 1
    fi
}
put MAIN "$main"
put SPARE "$spare"
echo "OK  MAIN  $main"
echo "    SPARE $spare"
echo "    escritas en $KEYS; la copia cifrada, en $COPY"
