#!/usr/bin/env python3
"""Ayudante de los ajustes de Menisco: edita la config de niri y el vidrio de Lniri.

Cada cambio se valida con `niri validate`; si la config queda mal, se deja como estaba
y se imprime el motivo (los ajustes lo muestran). niri recarga solo al guardarse el archivo.

Uso:
  menisco-niri.py esquinas 20
  menisco-niri.py espacio 16
  menisco-niri.py borde 40                     # opacidad del borde activo, en %
  menisco-niri.py salida HDMI-A-1 modo 1920x1080@143.999
  menisco-niri.py salida HDMI-A-1 escala 1.25
  menisco-niri.py salida HDMI-A-1 posicion 0 0
  menisco-niri.py salida HDMI-A-1 principal
  menisco-niri.py vidrio '{"refraccion":70,...}'
  menisco-niri.py atajo lanzador Mod+Space
  menisco-niri.py tabla                        # atajos para la tabla de Super+Shift+/
  menisco-niri.py juego on|off                 # modo juego: sin animaciones, sombras ni vidrio
  menisco-niri.py estela '{"encendida":true,"opacity":50,"lengthMs":25,...}'
"""
import json
import os
import re
import subprocess
import sys

NIRI = os.path.expanduser("~/.config/niri/config.kdl")
LNIRI = os.path.expanduser("~/.config/lniri")
ESTELA = os.path.join(LNIRI, "estela.kdl")

# Atajos que se pueden cambiar: id -> texto que identifica la accion en su linea.
ATAJOS = {
    "lanzador": '"lanzador" "toggle"',
    "ajustes": '"ajustes" "toggle"',
    "captura": "Mod+Shift+S",          # se busca por la tecla actual (Print hace lo mismo)
    "bloquear": '"bloqueo" "bloquear"',
    "terminal": 'spawn "kitty"',
    "cerrar": "close-window",
    "vista": "toggle-overview",
    "maximizar": "maximize-column;",
}


def leer(ruta):
    with open(ruta, encoding="utf-8") as f:
        return f.read()


def binario_lniri():
    """El Lniri instalado (o el compilado) entiende cursor.motion-blur; el niri de fabrica no."""
    for ruta in (os.path.expanduser("~/.local/share/lniri/lniri-estela"),
                 os.path.expanduser("~/.local/share/lniri/niri/target/release/niri")):
        if os.access(ruta, os.X_OK):
            return ruta
    return "niri"


def guardar_validando(ruta, texto, validar_con=None, validador=None):
    """Escribe y valida; si el validador rechaza la config, restaura la anterior."""
    anterior = leer(ruta) if os.path.exists(ruta) else None
    with open(ruta, "w", encoding="utf-8") as f:
        f.write(texto)
    r = subprocess.run([validador or "niri", "validate", "-c", validar_con or ruta], capture_output=True, text=True)
    if r.returncode != 0:
        if anterior is None:
            os.remove(ruta)
        else:
            with open(ruta, "w", encoding="utf-8") as f:
                f.write(anterior)
        error = (r.stderr or r.stdout).strip().splitlines()
        print("error: " + (error[-1] if error else "config invalida"))
        sys.exit(1)
    print("ok")


def bloque(texto, cabecera):
    """(inicio, fin) del bloque `cabecera {` ... `}` de primer nivel, o None."""
    m = re.search(r"^" + re.escape(cabecera) + r"\s*\{", texto, re.M)
    if not m:
        return None
    nivel, i = 0, m.end() - 1
    while i < len(texto):
        if texto[i] == "{":
            nivel += 1
        elif texto[i] == "}":
            nivel -= 1
            if nivel == 0:
                return m.start(), i + 1
        i += 1
    return None


def esquinas(n):
    t = leer(NIRI)
    t, k = re.subn(r"(geometry-corner-radius )\d+(\s*// esquinas-ventanas)", rf"\g<1>{int(n)}\2", t)
    if not k:
        sys.exit("error: falta la marca esquinas-ventanas")
    guardar_validando(NIRI, t)


def espacio(n):
    t = leer(NIRI)
    a, b = bloque(t, "layout")
    capa = re.sub(r"^(\s*gaps )\d+", rf"\g<1>{int(n)}", t[a:b], count=1, flags=re.M)
    guardar_validando(NIRI, t[:a] + capa + t[b:])


def borde(pct):
    alfa = round(int(pct) / 100 * 255)
    t = leer(NIRI)
    a, b = bloque(t, "layout")
    fa, fb = bloque(t[a:b], "    focus-ring")
    # ^\s* para no tocar "inactive-color", que tambien contiene "active-color".
    anillo = re.sub(r'^(\s*active-color ")#ffffff[0-9a-fA-F]{2}(")', rf"\g<1>#ffffff{alfa:02x}\2", t[a:b][fa:fb], flags=re.M)
    guardar_validando(NIRI, t[:a] + t[a:b][:fa] + anillo + t[a:b][fb:] + t[b:])


def salida(nombre, accion, *args):
    t = leer(NIRI)
    cab = f'output "{nombre}"'
    rango = bloque(t, cab)
    if not rango:
        t = t.rstrip("\n") + f"\n{cab} {{\n}}\n"
        rango = bloque(t, cab)
    a, b = rango
    cuerpo = t[a:b]

    def poner(clave, linea):
        nonlocal cuerpo
        if re.search(rf"^\s*{clave}\b", cuerpo, re.M):
            cuerpo = re.sub(rf"^\s*{clave}\b.*$", "    " + linea, cuerpo, count=1, flags=re.M)
        else:
            cuerpo = cuerpo[:-1].rstrip() + "\n    " + linea + "\n}"

    vivo = None
    if accion == "modo":
        poner("mode", f'mode "{args[0]}"')
        vivo = ["mode", args[0]]
    elif accion == "escala":
        poner("scale", f"scale {args[0]}")
        vivo = ["scale", args[0]]
    elif accion == "posicion":
        poner("position", f"position x={int(args[0])} y={int(args[1])}")
        vivo = ["position", "set", str(int(args[0])), str(int(args[1]))]
    elif accion == "principal":
        # Solo un monitor puede llevar focus-at-startup.
        t = re.sub(r"^\s*focus-at-startup\s*\n", "", t, flags=re.M)
        a, b = bloque(t, cab)
        cuerpo = t[a:b]
        cuerpo = cuerpo[:-1].rstrip() + "\n    focus-at-startup\n}"
    t = t[:a] + cuerpo + t[b:]
    guardar_validando(NIRI, t)
    if vivo:
        subprocess.run(["niri", "msg", "output", nombre] + vivo, capture_output=True)


def vidrio(js):
    v = json.loads(js)
    f = lambda clave, maximo: round(v[clave] / 100 * maximo, 2)
    optica = f"""        liquid-glass {{
            mode "kwin-glass"
            refraction-strength {f('refraccion', 6.0)}
            power-factor 2.4
            refraction-bevel-intensity {round(4 + v['refraccion'] / 100 * 18, 1)}
            refraction-offset-strength {round(2 + v['refraccion'] / 100 * 14, 1)}
            edge-thickness 0.3
            fringing {f('aberracion', 1.0)}
            glow-weight {f('brillo', 0.8)}
            edge-lighting {round(v['brillo'] / 100 * 1.5, 2)}
            saturation 1.3
        }}"""
    # El dock no esta aqui: su vidrio lo dibuja VidrioDock.qml.
    reglas = []
    if v.get("ventanas"):
        reglas.append(f"window-rule {{\n    background-effect {{\n        blur true\n        xray true\n{optica}\n    }}\n}}")
    if v.get("notificaciones"):
        reglas.append(f'layer-rule {{\n    match namespace="^hokum$"\n    background-effect {{\n        blur true\n        xray true\n{optica}\n    }}\n}}')
    texto = "// Generado por los ajustes de Menisco (menisco-niri.py vidrio). Se reescribe al cambiarlos.\n\n" + "\n\n".join(reglas) + "\n"
    activo = os.path.join(LNIRI, "vidrio-activo.kdl")
    with open(activo, "w", encoding="utf-8") as fh:
        fh.write(texto)
    # En modo juego queda vacio hasta salir (ver juego).
    if not os.path.exists(os.path.join(LNIRI, "vidrio-antes-de-jugar")):
        with open(os.path.join(LNIRI, "vidrio.kdl"), "w", encoding="utf-8") as fh:
            fh.write(texto if v.get("encendido", True) else "")

    # El desenfoque es del bloque blur de niri (lo comparten niri y Lniri).
    t = leer(NIRI)
    d = v["desenfoque"] / 100
    nuevo = f"blur {{\n    passes {1 if d < 0.34 else 2 if d < 0.67 else 3}\n    offset {round(0.5 + d * 2.5, 2)}\n    noise 0      // sin grano\n}}"
    t = re.sub(r"^blur \{.*?^\}", nuevo, t, count=1, flags=re.M | re.S)
    guardar_validando(NIRI, t)


def contiene(linea, marca):
    """La marca esta en la linea, sin mirar comillas: la config puede decir
    spawn "qs" "-p" ... "ipc" "call" "lanzador" "toggle" o spawn-sh "qs -p ... lanzador toggle"."""
    return marca.replace('"', "") in linea.replace('"', "")


def atajo(id_, tecla):
    if id_ not in ATAJOS:
        sys.exit("error: atajo desconocido")
    t = leer(NIRI)
    a, b = bloque(t, "binds")
    binds = t[a:b]
    lineas = binds.split("\n")
    marca = ATAJOS[id_]
    idx = next((i for i, l in enumerate(lineas)
                if not l.strip().startswith("//") and
                (l.strip().startswith(marca + " ") if id_ == "captura" else contiene(l, marca))), None)
    if idx is None:
        sys.exit("error: no encontre ese atajo en la config")
    vieja = lineas[idx].split()[0]
    if tecla != vieja and any(l.split() and l.split()[0].lower() == tecla.lower() for l in lineas
                              if not l.strip().startswith("//")):
        print(f"error: {tecla} ya esta en uso")
        sys.exit(1)
    lineas[idx] = lineas[idx].replace(vieja, tecla, 1)
    if id_ == "captura":
        ATAJOS["captura"] = tecla
    guardar_validando(NIRI, t[:a] + "\n".join(lineas) + t[b:])


def atajos():
    """Imprime {id: tecla actual} para que los ajustes los muestren."""
    t = leer(NIRI)
    a, b = bloque(t, "binds")
    r = {}
    for id_, marca in ATAJOS.items():
        for l in t[a:b].split("\n"):
            s = l.strip()
            if s.startswith("//") or not s:
                continue
            if (s.startswith(marca + " ") if id_ == "captura" else contiene(s, marca)):
                r[id_] = s.split()[0]
                break
    print(json.dumps(r))


# Tabla de atajos (Super+Shift+/): grupo, titulo y lo que identifica cada accion en su linea.
# Con dos acciones se juntan en una fila ("Super ← →"). Las teclas se leen de la config cada vez.
TABLA = [
    ("Menisco", "Lanzador", ['"lanzador" "toggle"']),
    ("Menisco", "Barra lateral", ['"barra" "toggle"']),
    ("Menisco", "Ajustes", ['"ajustes" "toggle"']),
    ("Menisco", "Esta tabla", ['"atajos" "toggle"']),
    ("Ventanas", "Cerrar ventana", ["close-window;"]),
    ("Ventanas", "Maximizar columna", ["maximize-column;"]),
    ("Ventanas", "Pantalla completa", ["fullscreen-window;"]),
    ("Ventanas", "Flotante o en mosaico", ["toggle-window-floating;"]),
    ("Ventanas", "Escritorio flotante o en fila", ['"ventanas" "modo"']),
    ("Ventanas", "Cambiar ancho", ["switch-preset-column-width;"]),
    ("Ventanas", "Juntar o separar columna", ["consume-or-expel-window-left;", "consume-or-expel-window-right;"]),
    ("Moverse", "Foco izquierda o derecha", ["focus-column-left;", "focus-column-right;"]),
    ("Moverse", "Mover columna", ["move-column-left;", "move-column-right;"]),
    ("Moverse", "Espacio arriba o abajo", ["focus-workspace-up;", "focus-workspace-down;"]),
    ("Moverse", "Llevar a otro espacio", ["move-column-to-workspace-up;", "move-column-to-workspace-down;"]),
    ("Moverse", "Vista general", ["toggle-overview;"]),
    ("Sistema", "Modo captura", ['"captura" "abrir"']),
    ("Sistema", "Captura completa", ["screenshot-screen;"]),
    ("Sistema", "Terminal", ['spawn "kitty"']),
    ("Sistema", "Bloquear pantalla", ['spawn "swaylock"']),
    ("Sistema", "Salir de niri", ['"salir" "toggle"']),
]
NOMBRES = {"Mod": "Super", "Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "Page_Up": "RePág",
           "Page_Down": "AvPág", "Slash": "/", "Period": ".", "Comma": ",", "BracketLeft": "[",
           "BracketRight": "]", "Print": "ImprPant", "Return": "Enter", "Space": "Espacio",
           "Escape": "Esc", "Minus": "-", "Equal": "="}


def tabla():
    """Imprime [{grupo, titulo, teclas: [..]}] con las teclas actuales, ya en nombres legibles."""
    t = leer(NIRI)
    a, b = bloque(t, "binds")
    lineas = [l.strip() for l in t[a:b].split("\n") if l.strip() and not l.strip().startswith("//")]
    # La captura de region vive en varias teclas (ImprPant y Super+Shift+S): se prefiere la de Super.
    lineas.sort(key=lambda l: not l.startswith("Mod+"))
    r = []
    for grupo, titulo, marcas in TABLA:
        combos = []
        for m in marcas:
            l = next((l for l in lineas if contiene(l, m) and "Wheel" not in l), None)
            if l:
                combos.append([NOMBRES.get(k, k) for k in l.split()[0].split("+")])
        if not combos:
            continue
        teclas = combos[0][:-1] + [c[-1] for c in combos] if all(c[:-1] == combos[0][:-1] for c in combos) \
            else [k for c in combos for k in c]
        r.append({"grupo": grupo, "titulo": titulo, "teclas": teclas})
    print(json.dumps(r, ensure_ascii=False))


ESTELA_PLANTILLA = """// Estela del cursor (motion blur), solo en Lniri. Se aplica al guardar, sin reiniciar.
// Valores de fábrica = los de CursorMotionBlur. Borre una línea para volver a su valor de fábrica.
cursor {
    motion-blur {
        // off                    // quite las barras de esta línea para apagar la estela
        opacity 50               // 1-100: qué tan sólida es la estela detrás del cursor (%)
        min-speed 30             // 0-50: sin estela por debajo de esta velocidad (cm/s); 0 = siempre
        length-ms 25             // 10-150: cuánto tiempo hacia atrás llega la estela (ms)
        hide-cursor true         // true/false: ocultar el cursor real al moverlo muy rápido
        hide-speed 30            // 20-300: velocidad a partir de la cual se oculta (cm/s)
        pause-in-fullscreen true // true/false: sin estela con juegos o apps en pantalla completa
    }
}
"""


def poner_linea_estela(t, clave, valor):
    """Cambia el valor de una linea de motion-blur sin tocar su comentario."""
    pat = re.compile(r"^(\s*" + re.escape(clave) + r"\s+)\S+(.*)$", re.M)
    if pat.search(t):
        return pat.sub(lambda m: m.group(1) + str(valor) + m.group(2), t, count=1)
    rango = bloque(t, "cursor")
    if not rango:
        return t
    a, b = rango
    cuerpo = t[a:b]
    sub = bloque(cuerpo, "    motion-blur")
    if not sub:
        return t
    ma, mb = sub
    linea = "\n        " + clave + " " + str(valor)
    return t[:a] + cuerpo[:mb - 1].rstrip() + linea + "\n    }" + cuerpo[mb:] + t[b:]


def estela(js):
    """Reescribe ~/.config/lniri/estela.kdl con los valores de Ajustes > Cursor."""
    v = json.loads(js)

    def entero(clave, defecto, minimo, maximo):
        try:
            n = round(float(v.get(clave, defecto)))
        except (TypeError, ValueError):
            n = defecto
        return max(minimo, min(maximo, n))

    encendida = bool(v.get("encendida", True))
    t = leer(ESTELA) if os.path.exists(ESTELA) else ESTELA_PLANTILLA
    if not bloque(t, "cursor"):
        t = ESTELA_PLANTILLA
    comentario_off = "// off                    // quite las barras de esta línea para apagar la estela"
    if encendida:
        if re.search(r"^[ \t]*off\b.*$", t, re.M):
            t = re.sub(r"^[ \t]*off\b.*$", "        " + comentario_off, t, count=1, flags=re.M)
        elif not re.search(r"^[ \t]*//[ \t]*off\b", t, re.M):
            t = t.replace("motion-blur {", "motion-blur {\n        " + comentario_off, 1)
    else:
        if re.search(r"^[ \t]*//[ \t]*off\b.*$", t, re.M):
            t = re.sub(r"^[ \t]*//[ \t]*off\b.*$", "        off", t, count=1, flags=re.M)
        elif not re.search(r"^[ \t]*off\b", t, re.M):
            t = t.replace("motion-blur {", "motion-blur {\n        off", 1)
    valores = [
        ("opacity", entero("opacity", 50, 1, 100)),
        ("min-speed", entero("minSpeed", 30, 0, 50)),
        ("length-ms", entero("lengthMs", 25, 10, 150)),
        ("hide-cursor", "true" if v.get("hideCursor", True) else "false"),
        ("hide-speed", entero("hideSpeed", 30, 20, 300)),
        ("pause-in-fullscreen", "true" if v.get("pauseInFullscreen", True) else "false"),
    ]
    for clave, valor in valores:
        t = poner_linea_estela(t, clave, valor)
    guardar_validando(ESTELA, t, validador=binario_lniri())


JUEGO = os.path.expanduser("~/.config/niri/juego.kdl")
# Lo que el modo juego pone encima de la config (config.kdl lo incluye al final, asi gana).
JUEGO_KDL = """// Modo juego de Menisco: lo escribe menisco-niri.py juego on y lo vacia juego off.
animations {
    off
}
layout {
    shadow {
        off
    }
}
"""


def juego(estado):
    """on: apaga animaciones, sombras y desenfoque de niri y el liquid glass de Lniri.
    off: lo devuelve todo; el vidrio solo si estaba encendido al entrar."""
    vidrio_kdl = os.path.join(LNIRI, "vidrio.kdl")
    marca = os.path.join(LNIRI, "vidrio-antes-de-jugar")
    if estado == "on":
        if os.path.getsize(vidrio_kdl) > 0:
            open(marca, "w").close()
            open(vidrio_kdl, "w").close()
        guardar_validando(JUEGO, JUEGO_KDL, NIRI)
    else:
        if os.path.exists(marca):
            with open(vidrio_kdl, "w", encoding="utf-8") as fh:
                fh.write(leer(os.path.join(LNIRI, "vidrio-activo.kdl")))
            os.remove(marca)
        guardar_validando(JUEGO, "", NIRI)


if __name__ == "__main__":
    orden, *resto = sys.argv[1:]
    {"esquinas": esquinas, "espacio": espacio, "borde": borde, "salida": salida,
     "vidrio": vidrio, "atajo": atajo, "atajos": atajos, "tabla": tabla, "juego": juego,
     "estela": estela}[orden](*resto)
