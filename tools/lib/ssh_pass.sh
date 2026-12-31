# tools/lib/ssh_pass.sh — cómo se entra por ssh en el servidor, para los guiones que lo hacen (se carga con `.`). Deja puestos
# HOST y SSH_OPTS:  ssh "${SSH_OPTS[@]}" "$HOST" …
#
# HOST: FM_SSH_HOST o, si no, el primero de dj-vera-server / djvemo-server que esté en tu ~/.ssh/config (cada PC lo tiene con
# un nombre).
# La passphrase de la llave sale, por este orden, de: un ssh-agent con la llave cargada · el archivo FM_SSH_PASSFILE
# (~/.ssh/id_rsa_pass, solo tuyo: chmod 600; lo lee ssh a través de SSH_ASKPASS, nunca se escribe ni se muestra) · el teclado ·
# sin terminal (lo lanza un agente), una VENTANA de tu escritorio (ksshaskpass o ssh-askpass): la escribes tú y solo la ve ssh.
# Si ya tienes una conexión compartida abierta (ssh -M -S ~/.ssh/cm-djvemo …; FM_SSH_CONTROL = otra), va por ella y no pide nada.
HOST="${FM_SSH_HOST:-}"
if [ -z "$HOST" ]; then
    HOST=dj-vera-server
    for h in dj-vera-server djvemo-server; do
        if grep -qiE "^[[:space:]]*host[[:space:]](.*[[:space:]])?$h([[:space:]]|\$)" "$HOME/.ssh/config" 2>/dev/null; then HOST="$h"; break; fi
    done
fi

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
