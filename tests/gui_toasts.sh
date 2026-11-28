#!/usr/bin/env bash
# Humo de la GUI en un Xvfb propio (:61): los avisos de abajo (rojo, verde, naranja) no tapan el mosaico. Antes, la
# rueda y los clics no llegaban a las teselas en una franja de hasta 165 px alrededor y por encima de los avisos, y
# parte seguía tapada aunque el aviso ya se hubiera ido. Abre dos COPIAS de A y una carpeta vacía (aviso rojo «Sin
# vídeos soportados») con intervalo de 2 s y 6 columnas, para que haya recorrido de scroll.
#  1. Con el rojo a la vista, la rueda mueve el mosaico en toda la zona de abajo, también encima del aviso y de su
#     texto, y un clic justo encima del aviso marca la tesela de debajo. Con la vista ampliada abierta, la rueda sobre
#     el texto del rojo (lo que sí coge el ratón) la mueve a la tesela siguiente, no el mosaico de detrás.
#  2. Rojo + naranja (Supr + Intro: «Borrando uno en 900 s»): la rueda llega igual; un clic sobre el texto del naranja
#     marca la tesela de debajo y otro la desmarca; la rueda sobre Cancelar también mueve el mosaico; Cancelar sigue
#     funcionando (el borrado se anula).
#  3. Los botones del rojo siguen respondiendo: Copiar deja el texto en el portapapeles y la X lo cierra.
#  4. Ya sin avisos, la rueda llega en toda la zona.
# Uso: tests/gui_toasts.sh <vídeo A, de 2 minutos o más> [out]
set -euo pipefail
VIDEO_A="$1"; OUT="${2:-/tmp/thumbsheet-gui-toasts}"; rm -rf "$OUT"; mkdir -p "$OUT/video/vacio" "$OUT/config/thumbsheet"
DIR="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
export DISPLAY=:61
export XDG_CACHE_HOME="$OUT/cache" XDG_CONFIG_HOME="$OUT/config" THUMBSHEET_AUDIO=0 THUMBSHEET_DEBUG=1 THUMBSHEET_DELETE_DELAY=900
EXT="${VIDEO_A##*.}"; K1="$OUT/video/uno.$EXT"; K2="$OUT/video/dos.$EXT"
cp -f "$VIDEO_A" "$K1"; cp -f "$VIDEO_A" "$K2"
echo '{"interval": 2, "cols": 6, "segpanel": false, "panel_w": 240}' > "$OUT/config/thumbsheet/settings.json"
Xvfb :61 -screen 0 1400x900x24 -nolisten tcp >/dev/null 2>&1 &
XPID=$!
trap 'kill $APP 2>/dev/null || true; kill $XPID 2>/dev/null || true' EXIT
sleep 1
L="$OUT/app.log"
python3 "$DIR/thumbsheet.py" "$K1" "$K2" "$OUT/video/vacio" >"$L" 2>&1 &
APP=$!
for i in $(seq 1 40); do WID=$(xdotool search --onlyvisible --classname thumbsheet 2>/dev/null | head -1 || true); [[ -n "$WID" ]] && break; sleep 0.25; done
[[ -n "${WID:-}" ]] || { echo "no aparece la ventana"; cat "$L"; exit 1; }
xdotool windowsize "$WID" 1400 900; xdotool windowmove "$WID" 0 0; sleep 0.3
eval "$(xdotool getwindowgeometry --shell "$WID")"
fail=0; ok() { echo "ok   $1"; }; ko() { echo "FAIL $1"; fail=1; }
shot() { sleep "${2:-0.5}"; import -window root "$OUT/$1.png"; }
waitfor() { local i; for i in $(seq 1 $((${2:-20}*4))); do grep -q "$1" "$L" && return 0; sleep 0.25; done; return 1; }
nv() { grep -c "vscroll: " "$L" || true; }
sel() { cat "$OUT"/cache/thumbsheet/*/selection.json 2>/dev/null | tr -d ' \n' || true; }
CX=$((X+WIDTH/2)); BOT=$((Y+HEIGHT))   # los avisos van centrados abajo
# rueda abajo y, si se ha movido, arriba otra vez; devuelve 0 si el mosaico se movió
wheel_at() { local b0; xdotool mousemove "$1" "$2"; sleep 0.05; b0=$(nv); xdotool click 5; sleep 0.15
  if [[ "$(nv)" -gt "$b0" ]]; then xdotool click 4; sleep 0.15; return 0; fi; return 1; }
# barrido de la zona de abajo (200 px de alto, 560 de ancho alrededor del centro); imprime los puntos que no llegan
sweep() { local x y bad=""
  for y in $(seq $((BOT-200)) 20 $((BOT-12))); do
    for x in $(seq $((CX-280)) 70 $((CX+280))); do wheel_at "$x" "$y" || bad="$bad $x,$y"; done
  done
  echo "$bad"; }
# caja del aviso rojo en una captura: "x1 x2 ymedio" (0 0 0 si no está)
redbox() { python3 - "$1" "$((BOT-Y-150))" <<'PY'
import sys, gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf
pb = GdkPixbuf.Pixbuf.new_from_file(sys.argv[1]); y0 = int(sys.argv[2])
px, rs, n = pb.get_pixels(), pb.get_rowstride(), pb.get_n_channels()
pts = [(x, y) for y in range(y0, pb.get_height()) for x in range(0, pb.get_width(), 2)
       if abs(px[y * rs + x * n] - 0xc6) < 12 and abs(px[y * rs + x * n + 1] - 0x28) < 12 and abs(px[y * rs + x * n + 2] - 0x28) < 12]
xs, ys = [p[0] for p in pts], [p[1] for p in pts]
print(min(xs), max(xs), (min(ys) + max(ys)) // 2) if pts else print("0 0 0")
PY
}
waitfor "fin: .*\[uno\.$EXT\]" 120 || { echo "no termina de generar uno.$EXT"; tail -5 "$L"; exit 1; }
sleep 1

# 1. rojo
grep -q "toast error: Sin vídeos soportados en vacio" "$L" && ok "aviso rojo a la vista: Sin vídeos soportados en vacio" || ko "no salió el aviso rojo"
shot 1-rojo 0.2
B=$(sweep); [[ -z "$B" ]] && ok "rojo: la rueda mueve el mosaico en toda la zona de abajo, también encima del aviso" || ko "rojo: la rueda no llega en:$B"
S0=$(sel); xdotool mousemove "$CX" $((BOT-95)) click 1; sleep 0.6; S1=$(sel)
[[ "$S1" != "$S0" && "$S1" == *'"segments":[['* ]] && ok "rojo: un clic justo encima del aviso marca la tesela de debajo" || ko "rojo: el clic encima del aviso no marcó nada ('$S0' → '$S1')"
xdotool click 1; sleep 0.6
# 1b. con la vista ampliada abierta, la rueda sobre el texto del rojo (que sí coge el ratón) mueve la vista ampliada
read -r RX1 RX2 RY < <(redbox "$OUT/1-rojo.png")
amp() { grep -o "ampliada: [0-9:]* ([a-z ]*)" "$L" | tail -1; }
xdotool mousemove "$CX" $((Y+300)) click 3; sleep 1.2; A0=$(amp)
xdotool mousemove $((X+RX1+60)) $((Y+RY)); sleep 0.1; xdotool click 5; sleep 0.6; A1=$(amp)
[[ -n "$A0" && "$A1" != "$A0" ]] && ok "vista ampliada: la rueda sobre el texto del rojo pasa a la tesela siguiente ($A0 → $A1)" \
  || ko "vista ampliada: la rueda sobre el texto del rojo no la movió ('$A0' → '$A1')"
xdotool mousemove "$CX" $((Y+300)) click 1; sleep 0.8
grep -q "ampliada: cerrada" "$L" && ok "vista ampliada cerrada con un clic" || ko "la vista ampliada no se cerró"

# 2. rojo + naranja
xdotool mousemove "$CX" $((Y+300)); xdotool key Delete; sleep 0.5; xdotool key Return
waitfor "toast espera: cancelar=" 10 || ko "no salió el aviso naranja"
sleep 0.6; shot 2-naranja 0.1
C=$(grep "toast espera: cancelar=" "$L" | tail -1 | sed 's/.*cancelar=//'); CBX=$((X+${C%,*})); CBY=$((Y+${C#*,}))
B=$(sweep); [[ -z "$B" ]] && ok "rojo + naranja: la rueda llega en toda la zona de abajo" || ko "rojo + naranja: la rueda no llega en:$B"
S0=$(sel); xdotool mousemove $((CBX-150)) "$CBY" click 1; sleep 0.6; S1=$(sel)
xdotool click 1; sleep 0.6; S2=$(sel)
[[ "$S1" == *'"segments":[['* && "$S2" != "$S1" ]] && ok "naranja: un clic sobre su texto marca la tesela de debajo y otro la desmarca" \
  || ko "naranja: el clic sobre el texto no llega a la tesela ('$S0' → '$S1' → '$S2')"
wheel_at "$CBX" "$CBY" && ok "naranja: la rueda sobre Cancelar mueve el mosaico" || ko "naranja: la rueda sobre Cancelar no llega al mosaico"
xdotool mousemove "$CBX" "$CBY" click 1
waitfor "toast espera: ninguno" 5 && [[ -f "$K1" ]] && ok "Cancelar sigue funcionando: borrado anulado, uno.$EXT sigue ahí" || ko "Cancelar no anuló el borrado"

# 3. los botones del rojo siguen respondiendo: Copiar y cerrar (se buscan por su color en la captura)
shot 3-rojo 0.1
read -r RX1 RX2 RY < <(redbox "$OUT/3-rojo.png")
if [[ "$RX2" -gt 0 ]]; then
  xdotool mousemove $((X+RX2-96)) $((Y+RY)) click 1; sleep 0.4
  CLIP=$(xclip -o -selection clipboard 2>/dev/null || true)
  [[ "$CLIP" == "Sin vídeos soportados en vacio" ]] && ok "rojo: Copiar sigue funcionando (portapapeles: '$CLIP')" || ko "rojo: Copiar no copió ('$CLIP')"
  xdotool mousemove $((X+RX2-32)) $((Y+RY)) click 1; sleep 0.6
  shot 4-sin-rojo 0.1
  python3 - "$OUT/4-sin-rojo.png" <<'PY' && ok "rojo: el botón de cerrar lo cierra" || ko "rojo: el botón de cerrar no lo cerró"
import sys, gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf
pb = GdkPixbuf.Pixbuf.new_from_file(sys.argv[1]); px, rs, n = pb.get_pixels(), pb.get_rowstride(), pb.get_n_channels()
red = sum(1 for y in range(pb.get_height() - 200, pb.get_height()) for x in range(0, pb.get_width(), 4)
          if abs(px[y * rs + x * n] - 0xc6) < 12 and abs(px[y * rs + x * n + 1] - 0x28) < 12 and abs(px[y * rs + x * n + 2] - 0x28) < 12)
sys.exit(0 if red < 20 else 1)
PY
else
  ko "no encuentro el aviso rojo en la captura"
fi

# 4. sin avisos
sleep 3.5
shot 5-sin-avisos 0.1
B=$(sweep); [[ -z "$B" ]] && ok "sin avisos: la rueda llega en toda la zona de abajo" || ko "sin avisos: la rueda no llega en:$B"
xdotool key ctrl+q; sleep 1
[[ $fail -eq 0 ]] && echo "TODO OK" || echo "HAY FALLOS (capturas en $OUT)"
exit $fail
