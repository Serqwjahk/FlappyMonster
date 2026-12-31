#!/bin/bash
# lichii_nro.sh — abre un .nro de LÖVE en el emulador Lichii SIN tocar el escritorio, saca fotos, guarda el registro y se cierra.
#
#   tools/lichii/lichii_nro.sh [opciones] <juego.nro> [argumentos del juego...]
#     -s <segundos>   cuánto dura (60)            -f "15 30 45"   segundos de las fotos ("15 30 55")
#     -k "40:c 45:d*2"  teclas (teclas.py)        -o <carpeta>    salida (~/FlappyMonster_pruebas/lichii/salida)
#     -d <ruta>       carpeta en la SD virtual (switch/flappymonster)
#     -n              sin corregir argv (para comprobar si un Lichii nuevo ya abre los juegos de LÖVE por sí solo)
#   Ej.: tools/lichii/lichii_nro.sh build/switch/nro/FlappyMonster.nro --bosstest guarida_cangrejo_rey easy
#
# POR QUÉ HACE FALTA: Lichii no le da al homebrew un argv[0] de verdad (nada, o la palabra fija «homebrew») y LÖVE lo
# necesita: sin él, get_app_arguments (love.cpp) no acaba nunca y llena la memoria; con «homebrew», PhysicsFS no arranca. En la
# consola el lanzador pasa «sdmc:/switch/…/juego.nro». Aquí se escribe eso en la memoria del juego, antes de su primera
# instrucción, por el depurador (gdbstub) del propio emulador. Ni el .nro ni el emulador se cambian.
#
# AISLADO (bwrap): sin red, sin sonido, sin mandos, sin el HOME de verdad, con su propia SD, configuración y pantalla (kwin
# virtual). NO sirve para medir rendimiento.
set -u
RAIZ=${LICHII_RAIZ:-$HOME/FlappyMonster_pruebas/lichii}; AQUI=$(cd "$(dirname "$0")" && pwd)
APP=$RAIZ/app/squashfs-root; PERFIL=$RAIZ/perfil_nro; GDB=${GDB:-/opt/devkitpro/devkitA64/bin/aarch64-none-elf-gdb}

# ── Dentro de la caja ────────────────────────────────────────────────────────
if [ "${1:-}" = --dentro ]; then
    W=$WAYLAND_DISPLAY
    ( a=0; for f in $L_FOTOS; do sleep $((f - a)); a=$f
        WAYLAND_DISPLAY=$W QT_QPA_PLATFORM=wayland timeout 15 spectacle -b -n -f -o "$L_SAL/foto_$f.png"; done ) > "$L_SAL/fotos.log" 2>&1 &
    [ -n "$L_TECLAS" ] && python3 "$L_AQUI/teclas.py" "$L_TECLAS" > "$L_SAL/teclas.log" 2>&1 &
    if [ -f "$L_SAL/argv.gdb" ]; then                          # (el juego espera parado al depurador; 198F = puerto 6543)
        ( for _ in $(seq 100); do grep -qi ':198F .* 0A ' /proc/net/tcp /proc/net/tcp6 && break; sleep 0.1; done
          exec "$L_GDB" -nx -batch -x "$L_SAL/argv.gdb" ) > "$L_SAL/gdb.log" 2>&1 &
    fi
    env -u WAYLAND_DISPLAY QT_QPA_PLATFORM=xcb "$L_APP/AppRun" -g "$L_NRO" > "$L_SAL/emulador.log" 2>&1
    echo "rc=$?" >> "$L_SAL/emulador.log"; exit
fi

# ── Opciones ─────────────────────────────────────────────────────────────────
SEGS=60 FOTOS="15 30 55" TECLAS="" SAL=$RAIZ/salida DIR=switch/flappymonster ARGV=1
while getopts "s:f:k:o:d:n" o; do case $o in
    s) SEGS=$OPTARG;; f) FOTOS=$OPTARG;; k) TECLAS=$OPTARG;; o) SAL=$OPTARG;; d) DIR=${OPTARG#/};; n) ARGV=0;; *) exit 2;; esac; done
shift $((OPTIND - 1)); [ -f "${1:-}" ] || { sed -n 2,10p "$0"; exit 2; }
NRO=$(realpath "$1"); shift; SAL=$(realpath -m "$SAL"); mkdir -p "$SAL" "$PERFIL"
exec 9> "$PERFIL/.uno"; flock -n 9 || { echo "ya hay otra prueba abierta"; exit 3; }
libre() { awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo; }
[ "$(libre)" -ge "${MIN_MB:-4300}" ] || { echo "poca memoria: $(libre) MB (hacen falta ${MIN_MB:-4300})"; exit 3; }
if [ ! -x "$APP/AppRun" ]; then                                # (una copia propia, sacada del AppImage instalado)
    A=$(ls -t "$HOME"/Applications/lichii*.AppImage 2>/dev/null | head -1); [ -n "$A" ] || { echo "no está el AppImage de Lichii"; exit 2; }
    mkdir -p "$RAIZ/app" && ( cd "$RAIZ/app" && APPIMAGELAUNCHER_DISABLE=1 "$A" --appimage-extract > /dev/null ) || exit 2
fi

# ── SD, configuración y argv ─────────────────────────────────────────────────
SD=$PERFIL/data/lichii/sdmc; CONF=$PERFIL/config/lichii; GUEST=$DIR/$(basename "$NRO")
mkdir -p "$SD/$DIR" "$CONF" "$PERFIL"/{home,cache,run}; chmod 700 "$PERFIL/run"
cmp -s "$NRO" "$SD/$GUEST" || cp --reflink=auto "$NRO" "$SD/$GUEST"
# (solo lo que deja este mismo script en la prueba anterior)
for f in fotos teclas gdb emulador pantalla; do rm -f "${SAL:?}/$f.log"; done
rm -f "${SAL:?}"/foto_[0-9]*.png "${SAL:?}/argv.gdb" "${SAL:?}/eden_log.txt" "${PERFIL:?}/data/lichii/log/eden_log.txt" "${PERFIL:?}/run/fm-lichii.lock"
{   printf '[Renderer]\nuse_asynchronous_gpu_emulation\\default=false\nuse_asynchronous_gpu_emulation=false\n\n'   # (con true no dibuja)
    printf '[Audio]\noutput_engine\\default=false\noutput_engine=3\n\n'                                            # (3 = null)
    printf '[Network]\nairplane_mode\\default=false\nairplane_mode=true\n\n'
    printf '[Miscellaneous]\nfirst_launch\\default=false\nfirst_launch=false\nflush_line\\default=false\nflush_line=true\n'
    printf 'log_filter\\default=false\nlog_filter=%s\n\n' "${LOG:-*:Info Debug.Emulated:Trace}"
    printf '[UI]\ncheck_for_updates_on_start\\default=false\ncheck_for_updates_on_start=false\nconfirmStop\\default=false\nconfirmStop=2\n\n'
    if [ $ARGV = 1 ]; then                                     # (hueco de sobra para el argv de verdad)
        printf '[Debugging]\nuse_gdbstub\\default=false\nuse_gdbstub=true\nprogram_args\\default=false\nprogram_args=%s\n' "$(printf 'x%.0s' $(seq 1000))"
    fi
} > "$CONF/qt-config.ini"
if [ $ARGV = 1 ]; then
    T="sdmc:/$GUEST${*:+ $*}"; case $T in *[\"\\]*) echo "los argumentos no pueden llevar comillas ni \\"; exit 2;; esac
    [ ${#T} -lt 1000 ] || { echo "argumentos demasiado largos"; exit 2; }
    # x0 = tabla de configuración de libnx: 4 entradas de 24 bytes; la tercera es el argv y su valor[1], la dirección del texto
    cat > "$SAL/argv.gdb" <<E
set pagination off
set confirm off
set architecture aarch64
target remote 127.0.0.1:6543
set \$t = *(unsigned long*)(\$x0 + 2*24 + 16)
printf "antes: %.20s\n", (char*)\$t
set {char[$(( ${#T} + 1 ))]}\$t = "$T"
printf "argv: %s\n", (char*)\$t
continue
E
fi

# ── En marcha ────────────────────────────────────────────────────────────────
U=lichii-nro-$$
systemd-run --user --scope -q --collect --unit=$U -p MemoryMax=${MAX_MEM:-4G} -p MemorySwapMax=0 timeout -k 5 "$SEGS" \
  bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --tmpfs /tmp --perms 1777 --dir /tmp/.X11-unix --tmpfs /run/user --tmpfs /dev/shm \
    --tmpfs /dev/snd --tmpfs /dev/input --tmpfs /run/udev --tmpfs /run/dbus --tmpfs "$HOME" --ro-bind "$APP" "$APP" --ro-bind "$AQUI" "$AQUI" \
    --bind "$PERFIL" "$PERFIL" --bind "$SAL" "$SAL" --unshare-net --unshare-pid --unshare-ipc --die-with-parent --new-session --clearenv \
    --setenv PATH /usr/bin --setenv LANG C.UTF-8 --setenv HOME "$PERFIL/home" --setenv XDG_CONFIG_HOME "$PERFIL/config" \
    --setenv XDG_DATA_HOME "$PERFIL/data" --setenv XDG_CACHE_HOME "$PERFIL/cache" --setenv XDG_RUNTIME_DIR "$PERFIL/run" \
    --setenv KWIN_WAYLAND_NO_PERMISSION_CHECKS 1 --setenv KWIN_SCREENSHOT_NO_PERMISSION_CHECKS 1 \
    --setenv L_SAL "$SAL" --setenv L_FOTOS "$FOTOS" --setenv L_TECLAS "$TECLAS" --setenv L_AQUI "$AQUI" --setenv L_GDB "$GDB" \
    --setenv L_APP "$APP" --setenv L_NRO "$SD/$GUEST" \
    dbus-run-session kwin_wayland --virtual --width 1280 --height 800 --no-lockscreen --no-global-shortcuts --socket fm-lichii --xwayland \
    --exit-with-session "$AQUI/lichii_nro.sh --dentro" > "$SAL/pantalla.log" 2>&1 9>&- &
P=$!; CG= pico=0; trap 'systemctl --user stop $U.scope 2>/dev/null' INT TERM
while kill -0 $P 2>/dev/null; do
    [ -n "$CG" ] || CG=$(systemctl --user show -p ControlGroup --value $U.scope 2>/dev/null)
    v=$(cat "/sys/fs/cgroup$CG/memory.peak" 2>/dev/null); [ -n "$CG" ] && [ -n "$v" ] && pico=$((v / 1048576))
    [ "$(libre)" -ge "${CORTE_MB:-1000}" ] || { echo "poca memoria en el PC ($(libre) MB): se cierra"; systemctl --user stop $U.scope; break; }
    sleep 0.3
done
wait $P; rc=$?; cp "$PERFIL/data/lichii/log/eden_log.txt" "$SAL/" 2>/dev/null
R=$SAL/eden_log.txt; echo "memoria: pico $pico MB · salida: $SAL"
grep -a '^argv:' "$SAL/gdb.log" 2>/dev/null
# 124 = seguía abierto al acabar el tiempo (bien). Otra cosa: se cerró antes (143/137 = tope de memoria o cortado)
if [ $rc -ne 124 ]; then echo "SE CERRÓ ANTES DE TIEMPO (rc=$rc)"; exit 1; fi
if grep -aqE 'ExitProcess: Process|ExceptionRaised|OnEmulationStopped' "$R"; then
    echo "EL JUEGO SE PARÓ:"; grep -aE 'ExitProcess: Process|ExceptionRaised' "$R" | head -5 | cut -c1-200; exit 1; fi
echo "ABIERTO hasta el final ($SEGS s)"
