#!/usr/bin/env python3
"""Sin ventana, unos segundos: la caché de un vídeo no depende de su nombre. Renombrado o movido fuera de la app (a otra
carpeta, o renombrando su carpeta), al abrirlo con su ruta nueva recupera su caché (miniaturas, selección, análisis) sin
lanzar ffprobe, en otra sesión o en la misma; una copia con la misma fecha tiene la suya; la caché de una versión
anterior pasa al formato nuevo al abrir su vídeo; Full (`CacheDirs.move`) la renombra con él. Y la limpieza de
huérfanas (`CacheDirs.collect`): sólo mira las que llevan 30 días sin usarse; borra las de vídeos que ya no están en su
carpeta o cambiaron, espera 90 días si tampoco está la carpeta (¿disco desconectado?) o si es de una versión anterior
(contados desde la primera limpieza), no toca las de vídeos que siguen ahí (las marca) ni lo que no es suyo, y corre
como mucho una vez al día.
Uso: tests/test_cache_rename.py <vídeo>"""
import os, sys, pathlib, tempfile, shutil, json, subprocess, time, hashlib
tmp = pathlib.Path(tempfile.mkdtemp(prefix="ts-cacherename-"))
os.environ["XDG_CACHE_HOME"] = str(tmp / "cache")   # antes de importar: fija CACHE_ROOT
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import thumbsheet as T

fails = 0
DAY = 86400


def check(cond, msg):
    global fails
    print(("ok   " if cond else "FAIL ") + msg)
    if not cond:
        fails += 1


probes = []
_run = subprocess.run


def counting_run(cmd, *a, **kw):   # cuenta los ffprobe que lanza el sondeo
    if cmd and os.path.basename(str(cmd[0])) == "ffprobe":
        probes.append(cmd)
    return _run(cmd, *a, **kw)


subprocess.run = counting_run


def open_doc(path, new_session=True):
    if new_session:
        T.CACHE._index = None   # otra sesión: el índice se rehace con un listdir
    d = T.Document(path)
    d.ensure_info()
    return d


def dirs():
    return sorted(p.name for p in T.CACHE_ROOT.iterdir() if p.is_dir())


def recorded(d):
    return json.loads((d / T.INFO_FILE).read_text(encoding="utf-8")).get("path")


try:
    vids = tmp / "videos"
    vids.mkdir()
    video = vids / ("uno" + pathlib.Path(sys.argv[1]).suffix)
    shutil.copy(sys.argv[1], str(video))

    # 1. primera vez: carpeta «contenido-ruta» con la ruta apuntada
    d1 = open_doc(video)
    check(d1.info is not None and not d1.info.from_cache and T._CACHE_NEW.match(d1.cache_dir.name) is not None,
          "primera vez: se sondea y la caché es %s" % d1.cache_dir.name)
    check(recorded(d1.cache_dir) == str(video), "info.json apunta la ruta del vídeo")
    (d1.cache_dir / "10.jpg").write_bytes(b"tesela")          # una miniatura «generada»
    d1.selection = T.Selection.from_json({"segments": [[10.0, 20.0]]})
    d1.save_selection()
    sel0 = d1.selection.to_json()

    # 2. renombrado fuera de la app, otra sesión
    ren = vids / ("renombrado" + video.suffix)
    os.rename(str(video), str(ren))
    n0 = len(probes)
    d2 = open_doc(ren)
    check(d2.info is not None and d2.info.from_cache and len(probes) == n0, "renombrado: sin ffprobe, datos de info.json")
    check((d2.cache_dir / "10.jpg").exists(), "renombrado: conserva las miniaturas")
    check(d2.selection.to_json() == sel0, "renombrado: conserva la selección %s" % d2.selection.to_json())
    check(d2.cache_dir.name == T.cache_name(ren.resolve(), d2.info.size, d2.info.mtime_ns) and not d1.cache_dir.exists()
          and len(dirs()) == 1, "renombrado: la caché se renombra a la suya, sin dejar la vieja (%s)" % dirs())
    check(recorded(d2.cache_dir) == str(ren), "renombrado: info.json apunta la ruta nueva")

    # 3. movido a otra carpeta, en la misma sesión (índice ya hecho)
    sub = vids / "sub"
    sub.mkdir()
    mov = sub / ren.name
    os.rename(str(ren), str(mov))
    n0 = len(probes)
    d3 = open_doc(mov, new_session=False)
    check(d3.info.from_cache and len(probes) == n0 and (d3.cache_dir / "10.jpg").exists() and len(dirs()) == 1,
          "movido a otra carpeta, misma sesión: la misma caché, sin ffprobe")

    # 4. carpeta renombrada (la ruta apuntada ya no tiene ni carpeta)
    sub2 = vids / "sub-renombrada"
    os.rename(str(sub), str(sub2))
    n0 = len(probes)
    d4 = open_doc(sub2 / mov.name)
    check(d4.info.from_cache and len(probes) == n0 and (d4.cache_dir / "10.jpg").exists() and len(dirs()) == 1,
          "carpeta renombrada: la misma caché, sin ffprobe")
    cur = sub2 / mov.name

    # 5. copia con la misma fecha y el original a la vista: caché propia, la del original intacta
    cp = vids / ("copia" + video.suffix)
    shutil.copy2(str(cur), str(cp))
    n0 = len(probes)
    d5 = open_doc(cp)
    check(d5.cache_dir != d4.cache_dir and d4.cache_dir.exists() and (d4.cache_dir / "10.jpg").exists()
          and not d5.info.from_cache and len(probes) > n0 and len(dirs()) == 2,
          "copia con la misma fecha: caché propia y se sondea; la del original sigue ahí")
    check(not d5.selection, "copia: no hereda la selección del original")
    check(open_doc(cur).cache_dir == d4.cache_dir, "el original sigue abriendo la suya")

    # 6. caché de una versión anterior (huella con la ruta dentro, sin ruta apuntada)
    old_v = vids / ("antiguo" + video.suffix)
    shutil.copy(sys.argv[1], str(old_v))
    st = old_v.stat()
    old_key = hashlib.sha1(("%s|%d|%d|%d" % (old_v.resolve(), st.st_size, st.st_mtime_ns, T.THUMB_MAX))
                           .encode("utf-8")).hexdigest()[:16]
    info = json.loads((d4.cache_dir / T.INFO_FILE).read_text(encoding="utf-8"))
    info.pop("path")
    (T.CACHE_ROOT / old_key).mkdir()
    (T.CACHE_ROOT / old_key / T.INFO_FILE).write_text(json.dumps(info), encoding="utf-8")
    (T.CACHE_ROOT / old_key / "20.jpg").write_bytes(b"tesela")
    n0 = len(probes)
    d6 = open_doc(old_v)
    check(d6.info.from_cache and len(probes) == n0 and (d6.cache_dir / "20.jpg").exists()
          and not (T.CACHE_ROOT / old_key).exists() and T._CACHE_NEW.match(d6.cache_dir.name) is not None,
          "versión anterior: pasa al formato nuevo con sus miniaturas, sin ffprobe")
    check(recorded(d6.cache_dir) == str(old_v), "versión anterior: info.json apunta ya la ruta")

    # 7. Full: CacheDirs.move con el vídeo renombrado
    full = vids / ("antiguo-cortado" + video.suffix)
    os.rename(str(old_v), str(full))
    new = T.CACHE.move(d6.cache_dir, full)
    check(new is not None and new.exists() and not d6.cache_dir.exists() and recorded(new) == str(full)
          and (new / "20.jpg").exists(), "Full: la caché pasa al nombre nuevo y apunta la ruta nueva")
    n0 = len(probes)
    check(open_doc(full).cache_dir == new and len(probes) == n0, "Full: reabrir el renombrado usa esa caché")

    # 8. limpieza de huérfanas
    shutil.rmtree(str(T.CACHE_ROOT))
    T.CACHE_ROOT.mkdir(parents=True)
    T.CACHE._index = None
    now = time.time()
    gcv = tmp / "gc"
    gcv.mkdir()

    def make(name, rec, age, content=None):
        """Una caché `name` (o, si es None, «contenido-ruta» para `rec`) con `age` días sin usarse."""
        if name is None:
            st = os.stat(rec)
            name = T.cache_name(rec, st.st_size, st.st_mtime_ns) if content is None else content + "-00000000"
        d = T.CACHE_ROOT / name
        d.mkdir()
        if rec is not None:
            (d / T.INFO_FILE).write_text(json.dumps({"v": T.INFO_VERSION, "path": str(rec)}), encoding="utf-8")
        (d / "10.jpg").write_bytes(b"x")
        os.utime(str(d), (now - age * DAY, now - age * DAY))
        return d

    def fresh_file(name):
        f = gcv / name
        f.write_bytes(b"video " + name.encode())
        return f

    alive_old = make(None, fresh_file("vivo.mp4"), 40)
    alive_new = make(None, fresh_file("vivo-reciente.mp4"), 2)
    g = fresh_file("borrado.mp4")
    gone_old = make(None, g, 40)
    g2 = fresh_file("borrado-reciente.mp4")
    gone_new = make(None, g2, 10)
    g.unlink(); g2.unlink()
    ch = fresh_file("cambiado.mp4")
    changed = make(None, ch, 40)
    st = ch.stat()
    os.utime(str(ch), ns=(st.st_atime_ns, st.st_mtime_ns + 7 * 10 ** 9))   # el mismo nombre, otro contenido
    away_dir = gcv / "disco"
    away_dir.mkdir()
    a1, a2 = away_dir / "fuera1.mp4", away_dir / "fuera2.mp4"
    a1.write_bytes(b"1"); a2.write_bytes(b"22")
    away_40 = make(None, a1, 40)
    away_100 = make(None, a2, 100)
    shutil.rmtree(str(away_dir))
    no_info_40 = make("%016x-%08x" % (1, 1), None, 40)
    no_info_100 = make("%016x-%08x" % (2, 2), None, 100)
    legacy = make("%016x" % 3, None, 200)
    foreign = make("otra-cosa", None, 500)
    leftover = make(".gc-%016x" % 4, None, 1)

    n = T.CACHE.collect(now=now, pause=0)
    gone = lambda d: not d.exists()
    check(not gone(alive_old) and not gone(alive_new), "limpieza: las de vídeos que siguen ahí se quedan")
    check(os.stat(str(alive_old)).st_mtime > now - DAY, "limpieza: la de un vídeo vivo sin usar 40 días queda marcada")
    check(gone(gone_old) and not gone(gone_new), "limpieza: vídeo borrado, 40 días sin usarse → fuera; 10 días → se queda")
    check(gone(changed), "limpieza: el fichero cambió (otro contenido en su ruta), 40 días → fuera")
    check(not gone(away_40) and gone(away_100), "limpieza: su carpeta tampoco está: 40 días se queda, 100 días → fuera")
    check(not gone(no_info_40) and gone(no_info_100), "limpieza: sin ruta apuntada: 40 días se queda, 100 días → fuera")
    check(not gone(legacy), "limpieza: versión anterior: en la primera limpieza se queda, aunque lleve 200 días")
    check(not gone(foreign), "limpieza: lo que no es una caché suya no se toca")
    check(gone(leftover), "limpieza: restos de una limpieza a medias, fuera")
    check(n == 4, "limpieza: %d borradas (esperadas 4)" % n)
    check(not any(p.name.startswith(".gc-") for p in T.CACHE_ROOT.iterdir()), "limpieza: no deja temporales")

    st_gc = json.loads((T.CACHE_ROOT / T.CACHE_GC_FILE).read_text(encoding="utf-8"))
    os.utime(str(gone_new), (now - 40 * DAY, now - 40 * DAY))
    check(T.CACHE.collect(now=now + 3600, pause=0) == 0 and gone_new.exists(), "limpieza: como mucho una vez al día")
    st_gc["since"] = now - 100 * DAY
    (T.CACHE_ROOT / T.CACHE_GC_FILE).write_text(json.dumps(st_gc), encoding="utf-8")
    n = T.CACHE.collect(now=now + 2 * DAY, pause=0)
    check(gone(gone_new) and gone(legacy) and not gone(alive_old) and not gone(foreign),
          "limpieza al día siguiente: la de 40 días y la de la versión anterior (100 días desde la primera) fuera")

    # 9. una caché recién adoptada no se tira aunque la limpieza la tuviera por huérfana
    v9 = vids / ("nueve" + video.suffix)
    shutil.copy(sys.argv[1], str(v9))
    d9 = open_doc(v9)
    os.utime(str(d9.cache_dir), (now - 40 * DAY, now - 40 * DAY))
    v9b = vids / ("nueve-b" + video.suffix)
    os.rename(str(v9), str(v9b))
    d9b = open_doc(v9b)   # la adopta y la marca: ya no lleva 40 días sin usarse
    T.CACHE.collect(now=now + 4 * DAY, pause=0)
    check(d9b.cache_dir.exists() and d9b.info.from_cache, "una caché adoptada (renombrado) no la tira la limpieza")
finally:
    shutil.rmtree(str(tmp), ignore_errors=True)

print("TODO OK" if not fails else "%d FALLOS" % fails)
sys.exit(1 if fails else 0)
