# thumbsheet

Sábana de miniaturas de vídeo para Linux (GTK3). Abres uno o varios vídeos y aparece un mosaico con
una captura cada N segundos. Controles, sin rótulos: el slider de intervalo (1 s, 2 s, 5, 10, 20, 30 s, 1, 5 o
10 min, con sus marcas), el de tamaño (teselas por fila, de 20 a la izquierda a 3 a la derecha: hacia la derecha,
más grandes; el ancho se adapta a la ventana), el toggle **Snap scroll** y, a la derecha del contador, los botones
**Cortar**, **Full** y **Eliminar**. Al cambiar el tamaño o el intervalo, la tesela que estaba en el centro del
visor sigue en el centro.

```
thumbsheet vídeo.mp4 [otro.mkv ...]   # o "Abrir con" desde el gestor de archivos (admite varios)
thumbsheet                            # sin argumentos: diálogo para elegir vídeos
```

- **Varios vídeos**: se listan en el panel izquierdo, **anidados por carpetas**, con una cabecera que dice cuántos
  hay (y cuántos ocultos) y un botón `+` para añadir más (también `Ctrl+O` o arrastrándolos a la ventana).
  **Carpetas**: el botón de carpeta (`Ctrl+Mayús+O`), arrastrar una carpeta a la ventana o pasarla como argumento
  añade todos los vídeos soportados que haya en ella y en sus subcarpetas (por extensión, sin ocultos), en orden
  natural por ruta; el recorrido va en un hilo aparte (una carpeta remota puede tardar) y la cabecera dice
  «buscando…» mientras tanto. Cada carpeta añadida (o la de un vídeo añadido suelto) es una fila raíz, con su ruta
  (`~` por el home), el recuento y dos botones; debajo van sus vídeos y luego una fila por subcarpeta con vídeos
  (ruta relativa, en orden natural); las subcarpetas vacías o sin vídeos no salen. Dentro de cada carpeta los
  vídeos van por orden de llegada (los de un recorrido, en orden natural; los que trae la vigilancia, al final).
  Los dos botones valen para todo el árbol de la raíz y se recuerdan por carpeta entre sesiones:
  - el **ojo** oculta los vídeos ya procesados (`<nombre>-cortado`, `-cortado-2`…); una subcarpeta que se queda
    sin nada a la vista desaparece también, hasta que llegue otro vídeo. Los ocultos quedan fuera del segundo
    plano y del recuento de caché;
  - la **vigilancia** pone un vigilante (inotify, vía Gio) en la carpeta y en todas sus subcarpetas, también las
    vacías y las que se creen después: al activarla entran los vídeos de la carpeta que no estuvieran ya en el
    panel, y desde entonces los que aparezcan se cargan solos cuando terminan de escribirse; todos entran en la
    cola de generación en segundo plano como los demás. Lo que escribe la propia app (`-cortado`) no se carga. No cuesta nada mientras no pasa nada; en una carpeta remota (gvfs, sshfs) sólo se ven los
    cambios hechos desde este equipo.

  Al borrar, cortar y borrar, o dar por bueno un vídeo se pasa al siguiente a la vista, saltando las filas de
  carpeta y los ocultos (si no hay ninguno después, al anterior); las flechas arriba/abajo e Inicio/Fin en el
  panel hacen lo mismo. Cada fila de vídeo muestra el nombre y duración, resolución y tamaño; los recortes de cada
  vídeo se guardan junto a su original, estén donde estén. A la derecha de la segunda línea, un mosaico de
  4×4 cuadritos indica qué parte de sus miniaturas para el intervalo actual está ya en caché, por
  dieciseisavos: los cuadritos negros se van llenando de arriba abajo; los que faltan se ven en gris claro
  mientras se generan, y si no hay nada en caché ni se está generando no aparece nada. Un aspa roja en su lugar significa que el vídeo no se puede
  abrir o no da fotogramas (el motivo, en el tooltip). Clic en una fila para ver su sábana. Cuando el vídeo a la vista termina de generarse, los demás
  se van generando **en segundo plano** al mismo intervalo, de uno en uno, pero sólo mientras no haya
  otra operación en marcha: generación del vídeo a la vista, corte, vista ampliada, sondeo de ficheros
  recién añadidos o borrado. Si empieza una, la de segundo plano se para (lo hecho queda en caché) y se
  retoma al terminar, para que lo interactivo vaya siempre lo más rápido posible.
- **Orden de generación**: lo que está en pantalla se genera primero, luego lo que viene por delante y al
  final lo que ha quedado atrás al hacer scroll; la cola se reordena con cada movimiento, así que en un
  equipo lento puedes avanzar por la sábana más deprisa de lo que se genera y ver siempre lo que miras.
  Cuenta como en pantalla la fila que se ve al menos a la mitad: la que sólo asoma un trozo por arriba o por
  abajo no manda, y tras un salto se empieza por la primera fila que se ve entera. Sólo cambia el orden, no el
  trabajo: el tiempo total es el mismo.
- **Estado**: junto a los botones, arriba el mensaje (capturas, duración, resolución, segmentos) y
  abajo una barra de progreso: generación del vídeo actual, generación en segundo plano (con el nombre
  del fichero) o avance del corte, con el tiempo que falta estimado por el ritmo medio de la operación
  (aparece en cuanto hay base para calcularlo y se refresca cada segundo). Mientras se analizan los
  ficheros recién añadidos (ffprobe, de uno en uno) la barra dice «Analizando k de n archivos…», y
  «Buscando vídeos en la carpeta…» mientras se recorre una carpeta; el segundo plano espera a que el
  análisis termine para no quitarle máquina. El análisis de cada vídeo se guarda en su caché (`info.json`):
  uno ya abierto en otra sesión no vuelve a pasar por ffprobe y está listo al instante. El vídeo a la vista que
  aún no se ha analizado se analiza ya, aparte, sin esperar su turno en la cola. Con miles de ficheros, las filas
  del panel entran por tandas: la ventana responde mientras tanto y el primer vídeo se ve en seguida.
- **Cambios de orientación o resolución**: cada miniatura sale con su propia proporción (también con el
  SAR de los anamórficos), sin deformar ni rellenar. En el mosaico, las filas de un vídeo así tienen
  altura propia: todas las teselas de una fila miden lo mismo de alto y el ancho va con su formato, de
  modo que una fila de verticales es más alta que una mixta y ésta más que una de horizontales; las
  columnas dejan de alinearse entre filas y no hay márgenes negros. En modo *tramos* ffmpeg no puede
  cambiar el tamaño de salida a mitad, así que las de otra proporción se re-encajan al terminar el tramo
  (un instante deformadas). La proporción de las no nominales se apunta en `aspects.json` junto a las
  miniaturas. Las cachés generadas por versiones anteriores para vídeos así traen la deformación o las
  bandas cocidas: bórralas para regenerarlas.
- **Zonas dañadas**: si de un instante no se puede sacar fotograma (vídeo truncado, datos corruptos),
  la tesela muestra un aspa roja en lugar de quedarse en gris. Queda anotado en la caché, así que no se
  vuelve a intentar; para reintentar, borra la caché de ese vídeo. En modo tramos, lo que un tramo no
  produce se reintenta una a una con seek antes de darlo por imposible, para que una zona dañada no
  arrastre a las teselas sanas de su tramo.
- **Vídeos que no se pueden reproducir**: si ffprobe no puede abrir un fichero (no es un vídeo, no tiene
  pista de vídeo, está cortado antes de la cabecera…) la fila lo dice y lleva un aspa roja; el resto de
  la lista sigue. Si ffprobe lo acepta pero ffmpeg no saca ningún fotograma (códec sin soporte, datos
  dañados de principio a fin), tras unas pocas capturas fallidas se comprueba una en mitad del vídeo y,
  si tampoco sale, se desiste: aspa roja en la fila, aviso rojo si estaba a la vista, y el segundo plano
  pasa al siguiente en vez de intentar una a una las cientos que quedan. No se deja anotado nada en la
  caché, por si fue algo pasajero (una carpeta remota caída): basta abrir ese vídeo para reintentarlo.
- **Selección**: clic = alternar una tesela; clic y arrastrar = aplicar a un rango contiguo;
  `Shift`+clic = seleccionar todo entre la última tesela pulsada y esta (o desde el principio si aún no
  se había pulsado ninguna); doble clic sobre una
  seleccionada = deseleccionar todo su tramo contiguo; `Ctrl+A` = seleccionar todo el vídeo. Las
  seleccionadas se recuadran en rojo. `Esc` deselecciona todo. Lo que se guarda son **segmentos de
  tiempo**, no teselas: una tesela está marcada si su tramo `[t, t+intervalo)` cae dentro de un
  segmento. Por eso al cambiar el intervalo la selección no se trocea: al afinarlo (10 → 5 s) las
  teselas intermedias aparecen marcadas; al engrosarlo (5 → 10 s) se ven marcadas las teselas que tocan
  el segmento (15–25 s muestra 10 y 20), pero el segmento guardado no cambia y al volver a la rejilla
  fina recupera sus bordes. Marcar o desmarcar una tesela suma o resta su tramo. Se recuerda por vídeo entre sesiones (en la caché).
  La barra de scroll lleva **marcas rojas** a la altura de las filas con teselas marcadas, para ver de un vistazo
  dónde están los segmentos y llegar a ellos.
- **Clic derecho** sobre una tesela: vista ampliada a toda la ventana. Sale al instante la miniatura
  ampliada y en una fracción de segundo la sustituye el fotograma a resolución nativa, que ffmpeg
  extrae aparte y queda en la caché (`full/`). Flechas `←`/`→` o la rueda (abajo avanza) pasan al fotograma
  anterior/siguiente (los vecinos se precargan), `Inicio`/`Fin` van al primero/último. Si la tesela está
  marcada, el fotograma lleva un **recuadro rojo**, como en el mosaico. `Mayús` marca la tesela que se ve (su
  tramo entra en los segmentos, como un clic en el mosaico) y, mientras se mantiene pulsada, la rueda o las flechas
  siguen marcando por las teselas que recorren, como arrastrar con el ratón; vale también partiendo de una ya
  marcada. Pulsar y soltar `Mayús` sobre una tesela marcada, sin moverse, la desmarca. Se cierra con clic o `Esc`,
  y el mosaico queda centrado en la última tesela vista (o en el instante en que se dejó el vídeo).
- **Reproducir desde ahí** (GStreamer, opcional): en la vista ampliada, `espacio` o el botón ▶ de la
  barra inferior reproduce el vídeo desde ese fotograma, con sonido, dentro de la misma ventana. La
  barra de progreso se puede arrastrar (hace de *scrubber*: en pausa muestra el fotograma exacto), las
  flechas y la rueda saltan ±intervalo (con `Ctrl`, ±1 s; en modo fotograma, `Ctrl` abre el vídeo en pausa
  en ese segundo, como el *scrubber*), clic sobre el vídeo pausa/reanuda, `Esc` cierra. El recuadro rojo se
  enciende y se apaga según el instante que se ve caiga o no dentro de un segmento, tanto reproduciendo como
  al saltar. `Mayús` marca el tramo de la tesela a la que pertenece el instante que se ve, y con `Mayús` pulsada
  la rueda o las flechas siguen marcando por los tramos que recorren; pulsar y soltar `Mayús` sobre un tramo ya
  marcado, sin moverse, lo desmarca. GStreamer elige
  solo el decodificador por hardware si lo hay (VA-API). Sin dispositivo de sonido, reproduce en silencio.
  `THUMBSHEET_AUDIO=0` silencia siempre.
- **Full** (también la tecla `F`): el vídeo entero vale tal cual: lo renombra a `<vídeo>-cortado.<ext>` (mismo
  contenedor, el contenido no se toca, como si se hubiera cortado de principio a fin) y lo quita de la lista, tras
  confirmar (Intro acepta, Esc cancela). Si ya existe ese nombre usa `-cortado-2`, `-cortado-3`… La caché de
  miniaturas se mueve con él, así que reabrir el renombrado no regenera nada. Mismas esperas y reintentos
  que Eliminar (ffmpeg con el vídeo abierto, «ocupado» en carpetas remotas).
- **Cortar**: corta los segmentos seleccionados y los une en `<vídeo>-cortado.mp4` (o `.mkv` si el
  contenedor original no admite copia) junto al original, con un único ffmpeg (demuxer `concat` con
  `inpoint`/`outpoint`, sin temporales). Dos modos:
  - *Sin pérdida* (por defecto): copia los streams tal cual, así que sólo puede cortar en keyframes.
    Cada borde se mueve **hacia fuera** al keyframe más cercano, de modo que nunca se pierde nada de lo
    seleccionado aunque pueda sobrar algo (el aviso final dice cuánto). Los keyframes se localizan con
    `ffprobe` leyendo sólo ventanas alrededor de cada borde, no el fichero entero. Tarda lo que tarde el
    disco en copiar. Los tramos salen en el orden del panel de segmentos; si al crecer hasta los keyframes
    dos tramos consecutivos en el corte se solapan, se funden en uno para no repetir fotogramas.
  - *Exacto al fotograma*: recodifica (H.264 CRF 20 + AAC). Preciso, pero recomprime y es lento.
  Al confirmar, el diálogo se cierra en seguida y el corte va a una **cola en segundo plano**: los cortes se hacen
  de uno en uno, por orden, mientras sigues con otros vídeos. Abajo queda un aviso con el que está en marcha, su
  progreso (también en el contador) y los que esperan, con **Cancelar**, que para el corte en marcha en el acto
  (su ffmpeg se mata y el temporal se borra) y quita de la cola los demás; si el corte acababa de terminar, se
  respeta igual: el resultado se retira y el original no se borra. Mientras el corte de un vídeo espera o
  está en marcha, ese vídeo no se puede eliminar, dar por bueno ni volver a cortar. Si cierras la app con cortes
  sin terminar, avisa (en el mismo diálogo que los borrados programados, si los hay): **Cerrar** (Intro) los
  cancela, sin dejar nada a medias y sin tocar los originales; **Volver** (Esc) deja que terminen. El resultado queda junto
  al original y no se añade al panel (si ya estaba cargado, se vuelve a sondear porque ha cambiado). El botón de la derecha del diálogo, **Cortar y
  borrar original**, hace las dos cosas de una vez: hay que pulsarlo dos veces seguidas (la primera
  sólo lo arma, en rojo, y se desarma solo a los 5 s), y el original se borra únicamente si el corte
  termina bien y la duración del resultado cuadra. Al confirmarlo, el vídeo sale de la lista y se abre el
  siguiente, como con Eliminar; si el corte se cancela o falla, vuelve a la lista con el original intacto.
  Con el teclado: `C` abre el diálogo e `Intro` confirma directamente **cortar y borrar original** (abrir el
  diálogo ya es el primer paso, así que no hace falta armar nada); `Alt+T` sólo corta, `Esc` cancela y las
  flechas eligen el modo.
- **Panel de segmentos** (derecha, plegable con el botón **Segmentos**): los tramos seleccionados en su
  orden de corte, cada uno con su primer y último fotograma, inicio y duración; la cabecera dice cuántos
  hay y cuánto suman. Arrastra una tarjeta (por cualquier punto menos la ×) para cambiar el orden, que es
  el que usa Cortar: mientras arrastras, las demás se deslizan para hacerle hueco y la
  tarjeta queda atenuada en el sitio donde va a caer (mitad superior de otra = delante de ella, mitad
  inferior = detrás; el hueco bajo la última = al final); al soltar se guarda ese orden, y Esc o soltar
  fuera lo deja como estaba. × quita el tramo; clic lleva el mosaico a ese instante. El orden se guarda
  con la selección y sobrevive a los retoques de los tramos.
- **Eliminar** (también la tecla `Supr`): borra el archivo de vídeo del disco directamente, sin papelera,
  tras confirmar (Intro acepta, Esc cancela). Al confirmar, el vídeo sale de la lista al momento y se pasa al
  siguiente, pero el disco no se toca hasta pasados 20 s: abajo queda un aviso «Borrando x en 19 s» con
  **Cancelar**, que lo devuelve a la lista como si nada (si hay varios programados, los anula todos). Así una
  segunda pulsación de Eliminar, por impaciencia, nunca cae sobre el que acababa de marcarse. Pasados los 20 s
  el borrado (el fichero y su caché de miniaturas, que pueden ser miles) va en segundo plano: antes espera a que
  terminen los ffmpeg que tuvieran el vídeo abierto y reintenta unos segundos si el sistema contesta «ocupado» o
  «permiso denegado» (en una carpeta remota, sftp por gvfs o sshfs, borrar un fichero abierto falla a veces por
  eso); al terminar sale el toast verde. Si cierras la app con borrados programados, avisa y pide confirmación:
  **Cerrar y borrar** (Intro) los hace ya, en segundo plano, sin esperar; **Volver** (Esc) deja la app abierta con
  su aviso. Lo programado queda apuntado en `~/.config/thumbsheet/pending-delete.json`: si la app muere antes de
  borrarlo, se borra al volver a abrirla (y ese vídeo no se carga aunque esté en lo que abras).
- **Avisos**: Cortar y Eliminar informan con un *toast* sobre el mosaico. Verde si ha ido bien,
  desaparece a los 3 s. Rojo si hubo un error: se queda hasta que lo cierres (`×` o `Esc`), con el texto
  seleccionable y un botón Copiar para pegar el mensaje donde haga falta. Ámbar, justo encima, el de los
  borrados programados, con su cuenta atrás y Cancelar, y encima de éste el de los cortes en cola, con el
  progreso y Cancelar. Ninguno tapa el mosaico: los clics y la rueda pasan a las teselas de debajo, también
  encima del propio aviso. Sólo sus botones, y el texto del rojo para seleccionarlo, cogen el clic; la rueda
  mueve el mosaico incluso sobre ellos.

La caché va por segundo, así que las capturas coincidentes entre intervalos se reutilizan: pasar de
30 s a 1 min no genera nada, y de 30 s a 10 s sólo genera los dos tercios que faltan. Lo ya generado no
se tira nunca (vive en la caché de disco). Los intervalos de 1 y 2 s decodifican el vídeo entero por
tramos (con GPU si la hay): en vídeos largos tardan.

Los sliders aplican su valor al soltar el ratón (mientras arrastras sólo se mueve el slider); con la
rueda o el teclado, al momento. Atajos: la rueda sobre cada slider mueve un paso; `Ctrl+rueda` sobre el mosaico o `Ctrl +/-` cambian
las teselas por fila (rueda arriba, más grandes); `Ctrl+Mayús+rueda` sobre el mosaico cambia el intervalo (rueda
arriba acerca: intervalo más corto, más teselas; abajo aleja), conservando la zona del vídeo a la vista como el
slider; `C` abre Cortar (Intro en el diálogo = cortar y borrar original); `Supr` abre Eliminar (Intro confirma);
`F` abre Full (Intro confirma);
flechas arriba/abajo, Inicio y Fin en el panel pasan al vídeo anterior/siguiente a la vista (saltan las filas de
carpeta y los ocultos); `Ctrl+A` selecciona todo; `Esc` deselecciona; `Ctrl+Q` cierra.

**Snap scroll** (toggle de la barra; se recuerda entre sesiones): el mosaico se desplaza por filas enteras. La
primera fila a la vista queda siempre completa y en el mismo sitio que la primera del vídeo con el scroll arriba
del todo, así que la rejilla no se mueve al desplazarse: sólo cambian las imágenes. La rueda baja o sube filas
enteras, tantas como desplazaría normalmente y como mínimo una; arrastrando la barra de scroll, el mosaico avanza
de fila en fila; y lo que mueve el scroll por su cuenta (centrar al cambiar tamaño o intervalo, ir a un segmento)
acaba también en una fila entera. Para que la última parada deje ver el final, el mosaico gana al final un relleno
en blanco de menos de una fila. En vídeos que cambian de orientación las filas no miden todas lo mismo: la fila de
arriba sigue quedando entera y en su sitio, pero las de debajo caen donde les toca según su altura.

## Instalación (Ubuntu / Mint / Debian)

```
sudo apt install ffmpeg python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-gdkpixbuf-2.0
git clone https://github.com/wozzeck/thumbsheet.git ~/ws/thumbsheet
~/ws/thumbsheet/install.sh      # enlaza ~/.local/bin/thumbsheet y registra la entrada de menú (sin sudo)
```

Actualizar: `git -C ~/ws/thumbsheet pull`; si ha cambiado `thumbsheet.desktop`, vuelve a ejecutar
`install.sh` (la entrada de menú instalada es una copia con las rutas resueltas).

Opcional, para decodificar por GPU (se usa sola si funciona): `intel-media-va-driver` (Intel
Broadwell+), `i965-va-driver` (Intel más antiguos) o `mesa-va-drivers` (AMD).

Opcional, para reproducir en la vista ampliada (sin esto el resto funciona igual):
```
sudo apt install gir1.2-gstreamer-1.0 gir1.2-gst-plugins-base-1.0 gstreamer1.0-gtk3 gstreamer1.0-libav gstreamer1.0-plugins-good
```
(`gstreamer1.0-vaapi` añade decodificación por GPU también al reproductor en equipos antiguos; en
GStreamer ≥ 1.22 el plugin `va` lo hace solo.)

## Cómo va de rápido (y por qué no atasca el equipo)

- **ffmpeg hace el trabajo** en procesos con `nice 10` + `ionice` best-effort: aprovecha toda la CPU
  libre pero cede ante el escritorio y cualquier otra cosa interactiva. Al cerrar la ventana o mover
  el slider de intervalo se matan los ffmpeg en marcha (y mueren con la app aunque la maten a ella).
- **Un worker por núcleo físico menos uno**, con tope por memoria disponible (~70 MB por ffmpeg).
  Medido: con 4 workers el paralelo ya satura la memoria/caché de la máquina; 19 workers sólo rascan
  un 15 % más de velocidad a cambio del triple de CPU y RAM. `THUMBSHEET_WORKERS=n` lo fuerza.
- **`OMP_NUM_THREADS=1` para cada ffmpeg.** El ffmpeg de Ubuntu arrastra un pool OpenMP de un hilo
  por núcleo que gira en `sched_yield` mientras el proceso vive, aunque se pida `-threads 1`:
  una captura de 0,1 s de trabajo real costaba 1,5 s de CPU (medido con `strace -c`: 20.000
  `sched_yield`). Con la variable, 0,13 s. No cambia el tiempo de reloj de una captura suelta, pero
  deja de calentar el equipo y de pisar a los demás workers.
- **Relleno de la sábana al hacer scroll**: un hilo decodifica las miniaturas visibles al tamaño de la tesela
  (último pedido primero, de arriba abajo) y sólo después precarga una pantalla por delante y por detrás; lo
  que está a la vista y el margen se calculan desde el visor real, no desde el recorte de cada repintado, para
  que al pintar una tesela recién llegada no se descarten las demás pendientes. `tests/bench_scrollfill.sh`
  mide cuánto tarda en completarse la pantalla tras un salto grande (unos 100 ms con 300 teselas a la vista).
- La **resolución de la miniatura no influye** en el tiempo (480 px y 160 px cuestan lo mismo):
  manda decodificar el vídeo a su resolución nativa, que no se puede evitar.
- **Dos estrategias según el vídeo**, elegidas midiendo el intervalo entre keyframes (GOP) con
  ffprobe sin decodificar nada:
  - *seek*: una búsqueda exacta por captura (`-ss` antes de `-i`), en paralelo, con `-threads 1` por
    proceso. Decodifica sólo desde el keyframe anterior hasta el instante pedido. Es la opción
    cuando el intervalo es grande respecto al GOP (lo normal con 30–300 s).
  - *tramos*: decodificación continua por trozos con `fps=1/N:round=up` cuando el intervalo es tan
    pequeño que el seek repetiría trabajo. Cada captura se publica en cuanto ffmpeg la escribe.
    En este modo se suman dos workers **VAAPI** si hay GPU, tras un autotest que compara un
    fotograma GPU/CPU (si el driver miente, se descarta sin ruido).
- Decodificador software con `-skip_frame noref -skip_loop_filter all`: sin B-frames ni desbloqueo,
  invisible a tamaño de miniatura y un 20–30 % más barato.
- **Dibujado del mosaico**: cada fotograma se compone en un lienzo de imagen en memoria y se sube al
  servidor gráfico de una vez; sólo se repintan las teselas que cambian (las recién decodificadas, las
  que cambian de selección), y una captura nueva no se pinta hasta que su miniatura está decodificada,
  y sólo si está a la vista. Las miniaturas se guardan ya como superficies cairo y las etiquetas de
  tiempo se escriben con la API de texto simple de cairo. Con 16 columnas y miles de teselas, un
  fotograma cuesta unos 5 ms mientras se genera y 2,6 ms en reposo; el estado de la barra se refresca
  como mucho seis veces por segundo y el recuento de caché de cada fila va en un hilo aparte.
- **Miles de vídeos en el panel** (medido con 3.000 vídeos ya abiertos en otra sesión): el análisis guardado
  (`info.json`) evita los dos ffprobe por vídeo de cada arranque, que con la cola de uno en uno eran minutos de
  «Analizando…» y dejaban esperando al vídeo elegido (ir al último de la lista: más de 60 s → 10 ms); el vídeo a
  la vista sin analizar se analiza aparte, sin esperar turno. Las filas entran por tandas de ~30 ms (antes, 1,5–3 s
  con la ventana congelada; ahora el primer vídeo se ve a los 0,5 s y el parón más largo es de 90 ms). El recuento
  de caché de los iconos sólo relee los vídeos que han cambiado (antes, todos cada vez que se analizaba o generaba
  uno: un núcleo entero ocupado sin parar) y no recorre en Python los ficheros de otros intervalos. Los hilos de
  trabajo que son todo Python (leer `info.json`, recontar cachés) ceden el GIL a menudo: si no, cada llamada a GTK
  del hilo de la interfaz espera su turno y la ventana va a tirones.
- **Lanzar ffmpeg**: la señal de muerte del padre (si la app muere, mueren sus ffmpeg) se fija con
  `setpriv --pdeathsig` en vez de con `preexec_fn`, porque con `preexec_fn` Python no puede usar `vfork`
  y cada lanzamiento es un `fork` completo, 5 ms en un proceso de 180 MB que además bloquea la memoria
  de todos los hilos mientras dura; con 13 workers arrancando a la vez, o uno por captura en modo
  *seek*, eran parones de la interfaz que crecían con la memoria de la app. Sin `setpriv` se usa el
  camino lento. La autoprueba de la GPU se hace una vez por tipo de vídeo y sesión.
- **Caché en disco** en `~/.cache/thumbsheet/<huella>/<segundo>.jpg` (miniaturas de 480 px de lado
  mayor, ~25 KB). Cambiar el intervalo reutiliza las capturas que coincidan (de 30 s a 10 s, un tercio
  ya está) y volver a abrir el vídeo es instantáneo. Junto a las miniaturas, `info.json` guarda el análisis
  del vídeo (duración, resolución, GOP…) y su ruta.
  - **Renombrar o mover un vídeo fuera de la app no pierde su caché.** La huella es `<tamaño+mtime>-<ruta>`.
    Al abrirlo con su ruta nueva se busca una caché del mismo tamaño y fecha cuyo vídeo ya no esté en la ruta
    apuntada, y se renombra a la suya: miniaturas, marcas y análisis siguen ahí, sin regenerar ni sondear.
    Vale también si se renombra o se mueve su carpeta. Una copia con la misma fecha, con el original aún a la
    vista, tiene su propia caché. Las cachés de versiones anteriores pasan al formato nuevo al abrir su vídeo.
  - **Cachés huérfanas.** Eliminar un vídeo desde la app borra su caché. Las de vídeos borrados o cambiados
    fuera de la app las borra una limpieza en segundo plano: un minuto después de arrancar, como mucho una vez
    al día y con la menor prioridad. Sólo mira las que llevan 30 días sin usarse:
    - si su vídeo sigue ahí, se queda (nunca se borra la caché de un vídeo que existe);
    - si ya no está en su carpeta, o en su ruta hay otro fichero, se borra;
    - si tampoco está su carpeta, por ejemplo un disco desconectado, espera a los 90 días;
    - las de versiones anteriores, que no apuntan la ruta, esperan 90 días desde la primera limpieza.
- **Mosaico virtual** (DrawingArea + cairo): sólo se decodifican las miniaturas visibles (más una
  pantalla por delante y por detrás), en un hilo aparte, al tamaño exacto de la tesela (libjpeg
  escala por DCT, es casi gratis) y con una caché LRU acotada (64 MB por defecto). Mover el slider
  de tamaño reescala con cairo lo que ya está en memoria y, al soltarlo, redecodifica al tamaño
  final. Sin WebKit ni proceso web.

Medido en un i7-13700H (portátil) con una grabación de Teams de 24 min (1080p, 16 fps, GOP 6 s):
intervalo 60 s → 24 capturas en 0,4 s; intervalo 5 s → 287 capturas en 11–12 s con 4 a 13 workers.
Una captura suelta cuesta 0,12 s de reloj y 0,13 s de CPU; la GPU por captura cuesta 0,23 s (la
inicialización de VAAPI), por eso sólo se usa en el modo tramos.

## Variables de entorno

| Variable | Efecto |
|---|---|
| `THUMBSHEET_HWACCEL=0` | no usar GPU (ffmpeg) |
| `THUMBSHEET_AUDIO=0` | reproducir siempre en silencio |
| `THUMBSHEET_WORKERS=4` | número de ffmpeg en paralelo (por defecto: núcleos físicos − 1, con tope por RAM) |
| `THUMBSHEET_THUMB_PX=320` | lado mayor de la miniatura guardada (por defecto 480; cambia la huella de caché) |
| `THUMBSHEET_SWITCH=0.005` | intervalo de cesión del GIL entre hilos en segundos (por defecto 0.002) |
| `THUMBSHEET_PIX_MB=32` | presupuesto de la caché de miniaturas decodificadas en memoria |
| `THUMBSHEET_DELETE_DELAY=3` | segundos entre confirmar Eliminar y el borrado real (por defecto 20) |
| `THUMBSHEET_DEBUG=1` | traza en stderr: plan elegido, GPU, tiempos |

Ajustes (intervalo, tamaño, ventana) se guardan en `~/.config/thumbsheet/settings.json`.

## Estructura

- `thumbsheet.py` — todo: sondeo (`VideoInfo`), planificador y workers (`Generator`), GPU (`Gpu`),
  caché/cargador (`PixCache`, `Loader`), mosaico y selección (`Sheet`), vista ampliada y reproductor
  (`Preview`, `PreviewLayer`, `Player`), corte (`expand_to_keyframes`, `cut_command`), segmentos y proyecto LLC
  (`selection_segments`, `write_llc_project`), vídeo abierto (`Document`), carpetas del panel y su vigilancia
  (`Folder`, `Gio.FileMonitor`), ventana (`ThumbSheet`).
- `thumbsheet` — lanzador; `thumbsheet.desktop` + `icon.svg` — entrada de menú; `install.sh`.
- `tests/` — comprobaciones sin pantalla del generador (ver `tests/README.md`).
