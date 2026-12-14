# Tests

- `test_generator.py <vídeo> [intervalos]` — sin pantalla. Genera para cada intervalo (por defecto 60 y 5),
  comprueba que no falta ninguna captura ni cambia el tamaño, y que los modos *seek* y *tramos*
  producen el mismo fotograma. Imprime tiempos. Usa un directorio temporal, no toca la caché real.
- `test_cut_order.py` — sin pantalla, unos segundos: el corte respeta el orden del panel de segmentos. Construye un
  vídeo de 6 s con un color por segundo y keyframe cada segundo, comprueba que `expand_to_keyframes` mantiene el
  orden pedido (fundiendo sólo tramos consecutivos que se solapan en el tiempo) y corta de verdad en los dos modos
  (copia de streams y exacto) mirando el color de cada tramo del resultado.
- `test_snap.py` — sin pantalla, instantáneo: paradas del «Snap scroll» (funciones `snap_*`): la parada más cercana,
  la última necesaria para ver el final y el relleno que la convierte en tope, los pasos de rueda, filas de altura
  propia (vídeos que cambian de orientación) y filas más altas que el visor (el final también es parada).
- `test_llc.py` — sin pantalla, instantáneo: segmentos a partir de la selección, fichero `-proj.llc`
  y ajuste del intervalo a múltiplos de 5.
- `test_damaged.py <vídeo mp4> [fracción]` — sin pantalla. Trunca una copia del vídeo (por defecto a la
  mitad) y comprueba, en modo seek y en modo tramos, que las capturas imposibles quedan marcadas
  (`<t>.fail`), forman un sufijo coherente con el corte, el documento cuenta como completo y una
  segunda pasada no las reintenta. También prueba `eta_text`. El vídeo debe tener la cabecera `moov`
  al principio (faststart), como los de WhatsApp o Teams.
- `test_orientation.py <clip horizontal>` — sin pantalla. Construye un vídeo que pasa de horizontal a
  vertical y vuelve (concat de un clip y su transpuesto) y comprueba, en modo seek y en modo tramos, que
  cada miniatura sale con su proporción real sin bandas, que el generador avisa de las verticales
  (`on_aspect`) y que quedan apuntadas en `aspects.json`.
- `test_delete.py <vídeo>` — sin ventana: `remove_with_retry` reintenta ante «ocupado» y `Generator.quiesce`
  deja sin ffmpeg vivos a un vídeo cancelado antes de borrarlo (carpetas remotas: sftp por gvfs, sshfs).
- `test_info_cache.py <vídeo>` — sin ventana, unos segundos: el sondeo se guarda en la caché del vídeo (`info.json`) y
  en otra sesión se reutiliza sin lanzar ffprobe y con los mismos datos; uno corrupto, de otra versión, con valores
  imposibles o con un campo de menos se ignora, se vuelve a sondear y se reescribe; si cambia la fecha del fichero, la
  caché es otra; `ensure_info` dice si esa llamada hizo el trabajo. Y el recuento de caché de los iconos del panel
  (`_doc_coverage`): capturas del plan hechas o marcadas, sin contar las de otros intervalos.
- `test_cache_rename.py <vídeo>` — sin ventana, unos segundos: la caché no depende del nombre del vídeo. Renombrado,
  movido a otra carpeta o con su carpeta renombrada fuera de la app, al abrirlo con la ruta nueva recupera su caché
  (miniaturas, selección, análisis) sin lanzar ffprobe, en otra sesión o en la misma; una copia con la misma fecha y
  el original a la vista tiene la suya; la de una versión anterior pasa al formato nuevo; Full (`CacheDirs.move`) la
  renombra con el vídeo. Y la limpieza de huérfanas (`CacheDirs.collect`): sólo mira las de 30 días sin usarse; borra
  las de vídeos que ya no están en su carpeta o cambiaron; espera a 90 días si tampoco está la carpeta, si no hay
  ruta apuntada o si es de una versión anterior (contados desde la primera limpieza); no toca las de vídeos que siguen
  ahí (las marca) ni lo que no es suyo; recoge restos de una limpieza a medias; corre como mucho una vez al día; y
  no tira una caché recién adoptada.
- `test_cut_cancel.py <vídeo>` — sin ventana, unos segundos: Cancelar un corte no espera a nadie. `run_cancellable`
  devuelve la salida normal y, con el aviso de cancelar o al pasar el tope, mata el proceso y vuelve al momento;
  `keyframes_near` y `expand_to_keyframes` con el aviso dado vuelven sin resultado sin lanzar nada. Y un Cancelar
  que llega con el corte ya escrito (ffmpeg acabó, la interfaz aún no lo había atendido) se respeta: `_cut_done` no
  borra el original de «cortar y borrar», retira el resultado y devuelve el vídeo a la lista.
- `test_pending.py` — sin ventana, instantáneo: el registro en disco de los borrados programados por Eliminar
  (`PendingDeletes`, `pending-delete.json` junto a la configuración): añadir sin repetir, quitar, releer, fichero
  ausente o corrupto, sin entradas no queda fichero; y un vídeo a la espera de borrarse no es un vecino al que pasar.
- `test_errors.py <vídeo mp4 faststart>` — sin ventana. Vídeos irreproducibles: un fichero de texto con
  extensión .mp4 (mensaje de una línea), `ensure_info` que no deja escapar excepciones, una copia con los
  datos a ceros (ffprobe la acepta; el generador desiste en segundos sin dejar marcas, en seek y en tramos,
  y reintenta en la siguiente pasada), un vídeo dañado sólo al principio (no desiste) y la carrera con la
  GPU (fallo en los últimos tramos con la CPU ya terminada: el generador tiene que acabar igualmente).
- `test_folders.py` — sin ventana, instantáneo: `find_videos` recorre carpetas y subcarpetas y devuelve sólo los
  ficheros soportados (por extensión, mayúsculas incluidas), sin ocultos, sin seguir enlaces a carpetas, en
  orden natural por ruta; varias carpetas a la vez; carpeta inexistente.
- `gui_folders.sh <vídeo A corto> [out]` — Xvfb propio (`:72`). Arranca la app con una CARPETA como único argumento
  (copias de A con distintos nombres y extensiones en subcarpetas, más ficheros que no son vídeo y uno oculto) y
  comprueba que entran sólo los soportados, en orden natural, y que se generan.
- `test_tree.py` — sin ventana, instantáneo: el panel anidado por carpetas. `is_cut_name` (qué cuenta como ya
  cortado), `pick_next` (a qué vídeo se pasa al borrar, procesar u ocultar: el siguiente a la vista o, si no, el
  anterior; carpetas y ocultos se saltan), `walk_videos` (vídeos y todas las carpetas recorridas, también las vacías)
  y las claves de orden de `Folder` (raíz, sus vídeos por orden de llegada, luego cada subcarpeta con los suyos).
- `gui_tree.sh <vídeo A corto> [out]` — Xvfb propio (`:68`). Árbol con copias de A (dos vídeos y un `-cortado` en la
  raíz, uno en `sub/`, un `-cortado` solo en `sub/done/` y una carpeta vacía): el panel anidado (la vacía no sale); el
  ojo oculta los `-cortado`, esconde `sub/done` y lo dice la cabecera; flechas e Inicio/Fin saltan filas de carpeta y
  ocultos; al borrar se pasa al siguiente a la vista; la vigilancia carga al activarse un vídeo que ya existía sin
  cargar, y después uno nuevo en la carpeta vacía, otro en la subcarpeta escondida (que reaparece) y una subcarpeta
  nueva movida con un vídeo dentro, y los cuatro se generan en segundo plano; el `-cortado` que escribe la app no se carga; al desactivarla no entra nada; ojo y vigilancia se
  guardan por carpeta y se restauran al reabrir.
- `test_focus.py` — sin pantalla, instantáneo: `focus_rows`, las filas que mandan en la prioridad de generación: la
  que asoma por arriba o por abajo sólo cuenta si se ve al menos la mitad de su alto (se empieza por la primera que
  se ve entera); si ninguna llega, todas las que tocan; rejilla regular y filas de altura propia.
- `test_marks.py` — sin pantalla, instantáneo: lo que hay detrás de las marcas rojas de la barra de scroll y del
  recuadro rojo de la vista ampliada: `mark_bands` (filas marcadas → bandas, consecutivas fundidas), `fit_rect`
  (encaje centrado sin deformar) y `Selection.contains` (instante dentro de algún segmento, fin excluido).
- `test_loader.py` — sin ventana, instantáneo: el cargador de miniaturas atiende lo visible antes que la precarga
  (y lo visible de arriba abajo), descarta lo que ya no está a la vista ni en el margen, y una petición visible
  saca la tesela de la cola de precarga.
- `bench_scrollfill.sh <vídeo largo> [out]` — banco, no pasa/falla (Xvfb `:74`). Con una sábana de miles de
  teselas en caché (la primera vez la genera, intervalo 1 s), salta por la barra y mide cuánto tarda en
  completarse la pantalla (trazas `salto:` / `lleno:`).
- `gui_keys.sh <vídeo A de unos minutos> [out]` — Xvfb propio (`:70`), tres copias de A. Zoom con la rueda:
  `Ctrl+rueda` cambia las teselas por fila y no el intervalo, `Ctrl+Mayús+rueda` cambia el intervalo (arriba
  acerca, abajo aleja) y no el tamaño, la rueda sola no cambia ninguno. Teclas: `C` sin segmentos no abre nada;
  con uno abre el diálogo de corte, `Esc` lo cierra sin tocar nada y `C` + `Intro` corta y borra el original (en
  modo exacto, elegido con la flecha abajo, para que un segundo `Intro` llegue con el corte en marcha y se compruebe
  que no lo cancela); `Ctrl+C` no abre el diálogo; `Supr` abre Eliminar, `Esc` no borra y `Supr` + `Intro` borra
  (pasados los 20 s de gracia).
- `gui_delete.sh <vídeo A corto> [out]` — Xvfb propio (`:66`), tres copias de A. Eliminar con gracia para cancelar:
  `Supr` + `Intro` pasa al siguiente al momento, el vídeo sale de la lista (fila, recuento, panel) y abajo queda el
  aviso «Borrando x en 20 s» con Cancelar, el fichero sigue en disco y queda apuntado en `pending-delete.json`;
  Cancelar lo devuelve a la lista y retira el apunte, sin borrar nada después; sin cancelar, a los 20 s se borra en
  segundo plano (toast verde, apunte fuera); `Ctrl+Q` con un borrado programado pregunta (Esc vuelve con el aviso
  intacto, Intro cierra y lo borra igualmente); al arrancar con un apunte pendiente se borran fichero y caché, el
  vídeo no se carga aunque venga en los argumentos y `Ctrl+Q` cierra sin preguntar.
- `gui_cutqueue.sh <vídeo A de 5 minutos o más> [out]` — Xvfb propio (`:65`), cinco copias de A. Los cortes van a una
  cola en segundo plano: `C` + Intro (exacto, de la 3.ª a la 10.ª tesela) cierra el diálogo al momento, pasa al
  siguiente, el vídeo sale de la lista y abajo aparece el aviso «Cortando… (y luego se borra el original)» con
  Cancelar; otro corte (`Alt+T`) espera en la cola y, mientras, su vídeo no se puede eliminar; Cancelar detiene el
  corte en marcha en el acto (sin ffmpeg vivos ni restos `-cortado`/`.part`), vacía la cola y el vídeo vuelve a la
  lista; cancelar nada más confirmar (fase de keyframes) también acaba en seguida; dos cortes seguidos se hacen en
  orden, el segundo arranca solo al acabar el primero; `F` abre Full, Esc no toca nada y `F` + Intro renombra.
  Cerrar con un borrado programado y un corte en marcha: `Ctrl+Q` avisa de las dos cosas, Esc vuelve y el corte
  sigue, Intro cierra (el borrado se hace, el corte se cancela sin restos ni ffmpeg vivos); al reabrir, sólo con
  un corte en marcha, el aviso habla sólo del corte e Intro («Cerrar») lo cancela.
- `gui_toasts.sh <vídeo A de 2 minutos o más> [out]` — Xvfb propio (`:61`), dos copias de A y una carpeta vacía
  (aviso rojo «Sin vídeos soportados»), a 2 s y 6 columnas. Los avisos no tapan el mosaico: con el rojo, con rojo y
  naranja a la vez y ya sin avisos, la rueda mueve el mosaico en toda la franja de abajo, también encima de los
  avisos y de Cancelar; un clic justo encima del rojo y otro sobre el texto del naranja marcan la tesela de debajo;
  con la vista ampliada abierta, la rueda sobre el texto del rojo la pasa a la tesela siguiente;
  los botones siguen respondiendo: Cancelar anula el borrado, Copiar deja el texto en el portapapeles y la `×` cierra
  el rojo. Con el código anterior la rueda no llegaba en una franja de hasta 165 px y los clics no llegaban.
- `gui_snap.sh <vídeo A de unos minutos> [out]` — Xvfb propio (`:69`), una copia de A a 10 s. La barra ya no tiene LLC
  y sí el toggle; sin snap la rueda va por píxeles; al activarlo salta a la fila entera más cercana y gana el relleno
  final (menos de una fila); con snap, la rueda y el arrastre de la barra de scroll sólo se paran en filas enteras,
  al final se ve la última fila y la rejilla sigue alineada, y Ctrl+rueda recentra en una parada de la rejilla nueva;
  el toggle se guarda y al desactivarlo la rueda vuelve a ir por píxeles.
- `gui_rename.sh <vídeo A corto> [out]` — Xvfb propio (`:60`). Renombrar un vídeo fuera de la app: se genera una
  copia de A con una tesela marcada y se cierra; renombrada con `mv` y abierta con el nombre nuevo, adopta su caché
  (todo en caché, 0 por hacer), sigue la marca y queda una sola carpeta de caché, que apunta la ruta nueva; Eliminar
  el renombrado no deja ninguna caché huérfana. Con el código anterior fallan 5 comprobaciones.
- `gui_full.sh <vídeo A corto> [out]` — Xvfb propio (`:71`). Botón Full con dos copias de A: Esc en el diálogo no
  toca nada; Intro renombra a `-cortado.<ext>` sin cambiar el contenido (md5), quita el vídeo de la lista, pasa al
  siguiente, toast verde, mueve la caché a la clave del nombre nuevo y al reabrir el renombrado no regenera.
- `gui_errors.sh <vídeo A corto> <vídeo L mp4 faststart> [out]` — Xvfb propio (`:76`). Abre A, una copia de
  L con los datos a ceros, un texto con extensión .mp4 y otra copia de A: aspa roja en los dos rotos, el
  segundo plano pasa de largo y genera la última copia, sin marcas `.fail`; al pinchar en el vídeo a ceros
  se reintenta, vuelve a error con toast rojo y la cola no se queda esperando.
- `gui_segdrag.sh <vídeo A corto> [out]` — Xvfb propio (`:75`). Reorden en vivo del panel de segmentos: tres
  tramos sueltos; arrastrar la 3.ª tarjeta hasta la 1.ª (a medio arrastre ya está colocada delante, el icono
  es la tarjeta entera, las demás se han deslizado con animación y no se ha guardado nada), soltar; arrastrar
  la 1.ª al hueco bajo la última; arrastrar y cancelar con Esc; clic en una tarjeta (ir al instante) y ×.
  También comprueba que la fila del panel de vídeos acaba con el tamaño del fichero.
- `gui_smoke.sh <vídeo A> <vídeo B> [out]` — abre la app en un Xvfb propio (no toca tu pantalla) con
  COPIAS de A y de B (las dos se borran durante la prueba; los originales no se tocan), y con xdotool: rueda sobre el slider de intervalo, clic y arrastre de
  teselas (marca roja en la barra de scroll), vista ampliada (flechas y rueda, recuadro rojo al entrar y salir de un segmento,
  Mayús para marcar/desmarcar y arrastrar con la rueda, reproducción muda, seek ±intervalo y ±1 s con Ctrl), un corte que falla a
  propósito (toast rojo; Esc lo cierra), Cortar, cambio de vídeo, Escape, Cortar y borrar original
  (doble pulsación: comprueba que una sola o una tardía no borran, y que al confirmar el diálogo se cierra en
  seguida porque el corte va a la cola), Eliminar con confirmación (sale de la lista al
  momento y se borra a los 20 s, con aviso para cancelar), Ctrl+Q, y
  SIGKILL en plena generación. Deja capturas PNG en `out`. Requiere `Xvfb`,
  `xdotool`, `import` (ImageMagick). Caché y ajustes van aislados en `out`.
