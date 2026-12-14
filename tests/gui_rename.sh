#!/usr/bin/env bash
# Humo de la GUI en un Xvfb propio (:60): renombrar un vídeo fuera de la app no pierde su caché ni la deja huérfana.
#  1. Abre una COPIA de A (intervalo de 2 s, 6 columnas), espera a que se generen las miniaturas, marca una tesela y cierra.
#  2. La renombra fuera de la app (mv) y la abre con el nombre nuevo: la caché se adopta (log «adoptada»), todo está
#     en caché (0 por hacer), sigue la marca y queda una sola carpeta de caché, que apunta ya la ruta nueva.
#  3. Eliminar (Supr + Intro) el renombrado se lleva su caché: no queda ninguna carpeta.
# Uso: tests/gui_rename.sh <vídeo A corto> [out]
set -euo pipefail
VIDEO_A="$1"; OUT="${2:-/tmp/thumbsheet-gui-rename}"; rm -rf "$OUT"; mkdir -p "$OUT/video"
DIR="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
export DISPLAY=:60
export XDG_CACHE_HOME="$OUT/cache" XDG_CONFIG_HOME="$OUT/config" THUMBSHEET_AUDIO=0 THUMBSHEET_DEBUG=1 THUMBSHEET_DELETE_DELAY=1
EXT="${VIDEO_A##*.}"; K1="$OUT/video/uno.$EXT"; K2="$OUT/video/uno renombrado.$EXT"; C="$OUT/cache/thumbsheet"
cp -f "$VIDEO_A" "$K1"; mkdir -p "$OUT/config/thumbsheet"
echo '{"interval": 2, "cols": 6, "segpanel": false}' > "$OUT/config/thumbsheet/settings.json"
Xvfb :60 -screen 0 1400x900x24 -nolisten tcp >/dev/null 2>&1 &
XPID=$!
APP=
trap 'kill $APP 2>/dev/null || true; kill $XPID 2>/dev/null || true' EXIT
sleep 1
fail=0; ok() { echo "ok   $1"; }; ko() { echo "FAIL $1"; fail=1; }
waitfor() { local i; for i in $(seq 1 $((${3:-20}*4))); do grep -q "$1" "$2" && return 0; sleep 0.25; done; return 1; }
ndirs() { find "$C" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l; }
sel() { cat "$C"/*/selection.json 2>/dev/null | tr -d ' \n' || true; }
start() {   # arranca la app con $1 y deja la ventana en 1400x900 en (0,0)
  python3 "$DIR/thumbsheet.py" "$1" >"$2" 2>&1 &
  APP=$!
  local i; for i in $(seq 1 40); do WID=$(xdotool search --onlyvisible --classname thumbsheet 2>/dev/null | head -1 || true); [[ -n "$WID" ]] && break; sleep 0.25; done
  [[ -n "${WID:-}" ]] || { echo "no aparece la ventana"; cat "$2"; exit 1; }
  xdotool windowsize "$WID" 1400 900; xdotool windowmove "$WID" 0 0; sleep 0.3
  eval "$(xdotool getwindowgeometry --shell "$WID")"
}

# 1. primera sesión: se genera y se marca una tesela
L1="$OUT/app1.log"; start "$K1" "$L1"
waitfor "fin: .*\[uno\.$EXT\]" "$L1" 90 || { echo "no termina de generar uno.$EXT"; tail -5 "$L1"; exit 1; }
sleep 0.8
G=$(grep "geometry:" "$L1" | tail -1); SX=$(echo "$G" | sed -E 's/.* sheet=([0-9]+),.*/\1/'); SY=$(echo "$G" | sed -E 's/.* sheet=[0-9]+,([0-9]+).*/\1/')
CW=$(echo "$G" | sed -E 's/.* cell=([0-9]+)x.*/\1/'); CH=$(echo "$G" | sed -E 's/.* cell=[0-9]+x([0-9]+).*/\1/')
TX=$((X+SX+8+CW/2)); TY=$((Y+SY+8+CH/2))   # centro de la primera tesela
xdotool mousemove "$TX" "$TY" click 1; sleep 0.8
S1=$(sel); [[ "$S1" == *'"segments":[['* ]] && ok "primera sesión: generado y una tesela marcada" || ko "no quedó marcada ninguna tesela ('$S1')"
[[ "$(ndirs)" == 1 ]] && ok "una carpeta de caché ($(ls "$C" | grep -v json | head -1))" || ko "carpetas de caché: $(ndirs)"
xdotool key ctrl+q; sleep 1.2; kill $APP 2>/dev/null || true; APP=

# 2. renombrado fuera de la app y abierto con el nombre nuevo
mv "$K1" "$K2"
L2="$OUT/app2.log"; start "$K2" "$L2"
waitfor "fin: " "$L2" 40 || true
grep -q "caché uno renombrado.$EXT: .*(adoptada)" "$L2" && ok "nombre nuevo: adopta la caché del nombre viejo" || ko "no se adoptó la caché: $(grep 'caché' "$L2" | tail -1)"
ST=$(grep -o "start: .*" "$L2" | head -1); [[ "$ST" == *" 0 por hacer"* ]] && ok "nombre nuevo: todo en caché ($ST)" || ko "nombre nuevo: regenera ('$ST')"
[[ "$(ndirs)" == 1 && "$(sel)" == "$S1" ]] && ok "nombre nuevo: sigue la tesela marcada" || ko "la marca se perdió ('$S1' → '$(sel)')"
P=$(python3 -c "import json,glob; print(json.load(open(glob.glob('$C/*/info.json')[0]))['path'])" 2>/dev/null || true)
[[ "$(ndirs)" == 1 && "$P" == "$K2" ]] && ok "una sola carpeta de caché, que apunta la ruta nueva" || ko "carpetas: $(ndirs), ruta apuntada: '$P'"

# 3. Eliminar el renombrado se lleva su caché
sleep 0.5; xdotool mousemove "$TX" "$TY"; xdotool key Delete; sleep 0.8; xdotool key Return
waitfor "borrado: uno renombrado.$EXT" "$L2" 15 && ok "Eliminar: borrado el renombrado" || ko "no se borró: $(grep 'eliminar\|borrado' "$L2" | tail -1)"
sleep 0.5
[[ ! -f "$K2" && "$(ndirs)" == 0 ]] && ok "Eliminar: no queda ninguna caché huérfana" || ko "tras Eliminar: fichero $([[ -f "$K2" ]] && echo sigue || echo fuera), carpetas de caché: $(ndirs)"
xdotool key ctrl+q; sleep 1; kill $APP 2>/dev/null || true; APP=
grep -q "Traceback" "$L1" "$L2" && ko "traceback en el log" || ok "sin tracebacks"
[[ -f "$VIDEO_A" ]] || { echo "¡¡el vídeo ORIGINAL ha desaparecido!!"; fail=1; }
[[ $fail -eq 0 ]] && echo "TODO OK" || echo "HAY FALLOS (logs en $OUT)"
exit $fail
