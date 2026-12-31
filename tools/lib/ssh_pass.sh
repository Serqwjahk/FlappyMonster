# tools/lib/ssh_pass.sh — la passphrase de la llave de ssh, para los guiones que entran en el servidor (se carga con `.`).
# Sale, por este orden, de: un ssh-agent con la llave cargada · el archivo FM_SSH_PASSFILE (~/.ssh/id_rsa_pass, solo tuyo:
# chmod 600; lo lee ssh a través de SSH_ASKPASS, nunca se escribe ni se muestra) · el teclado.
PASSFILE="${FM_SSH_PASSFILE:-$HOME/.ssh/id_rsa_pass}"
ASKPASS=""
if ! ssh-add -l >/dev/null 2>&1 && [ -r "$PASSFILE" ]; then
    ASKPASS="$(mktemp)"
    trap 'rm -f "$ASKPASS"' EXIT
    printf '#!/bin/sh\nexec cat "%s"\n' "$PASSFILE" > "$ASKPASS"
    chmod 700 "$ASKPASS"
    export SSH_ASKPASS="$ASKPASS" SSH_ASKPASS_REQUIRE=force
fi
