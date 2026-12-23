import QtQuick
import Quickshell

// Icono de una app con la forma, el estilo y el brillo del borde de Ajustes > Color y estilo > Iconos.
// Solo cambian los que enmarco menisco-enmarcar (Estilo.iconosEnmarcados); el resto sale del tema tal cual.
// Lo usan el dock y la vista previa de Ajustes.
// Al cambiar forma o estilo, la version nueva entra sobre la vieja (dos capas que se funden).
Item {
    id: ic
    required property string nombre            // nombre del icono (Icon= del .desktop)
    property string forma: Estilo.valor("iconoForma")
    property string estilo: Estilo.valor("iconoEstilo")
    property string brillo: Estilo.valor("iconoBrillo")
    property string tono: Estilo.valor("iconoTono")
    property bool encima: false                 // puntero encima: la luz lo sigue y brilla un 50 % mas
    property real puntoX: 0                     // -0.5..0.5, donde esta el puntero
    property real puntoY: 0
    property int duracion: 140                  // seguir al puntero
    property int duracionCambio: Estilo.t(420)  // cambiar de forma, estilo o brillo
    property real nitidez: 1.25                 // sourceSize = lado * nitidez (para que siga nitido al crecer)
    // Liquid glass (estilo Transparente): lo que hay detras, como textura, y donde cae el icono en ella
    // (x, y, ancho, alto en px de esa textura). Sin esto, Transparente es un vidrio plano.
    property var fondoTextura: null
    property rect zonaFondo: Qt.rect(0, 0, 1, 1)
    property size tamFondo: Qt.size(1, 1)

    readonly property bool enmarcado: Estilo.iconosEnmarcados.indexOf(nombre) >= 0
    readonly property string base: "file://" + Estilo.carpetaIconos + "/dock/"

    // Brillo: el nivel se anima al cambiar el ajuste; el realce, al pasar el puntero.
    readonly property real nivel: ({ apagado: 0, sutil: 0.6, normal: 1, marcado: 1.6 })[brillo] ?? 0.6
    property real nivelVisto: nivel
    Behavior on nivelVisto { NumberAnimation { duration: ic.duracionCambio; easing.type: Easing.InOutCubic } }
    property real realce: encima ? 1.5 : 1
    Behavior on realce { NumberAnimation { duration: ic.duracion; easing.type: Easing.OutCubic } }
    property real lx: -0.707 + (encima ? puntoX : 0) * 1.8
    property real ly: -0.707 + (encima ? puntoY : 0) * 1.8
    Behavior on lx { NumberAnimation { duration: ic.duracion; easing.type: Easing.OutCubic } }
    Behavior on ly { NumberAnimation { duration: ic.duracion; easing.type: Easing.OutCubic } }

    // Dos capas: la visible y la que entra. Cada cambio carga la oculta y se cruzan.
    property bool usaA: true
    function cambiar() {
        if (!capaA.forma) return;   // aun arrancando
        if (usaA) { capaB.forma = forma; capaB.estilo = estilo; capaB.tono = tono; } else { capaA.forma = forma; capaA.estilo = estilo; capaA.tono = tono; }
        usaA = !usaA;
    }
    onFormaChanged: cambiar()
    onEstiloChanged: cambiar()
    onTonoChanged: if (estilo === "tintado") cambiar(); else { capaA.tono = tono; capaB.tono = tono; }
    Component.onCompleted: { capaA.forma = forma; capaA.estilo = estilo; capaA.tono = tono; }

    Capa { id: capaA; activa: ic.usaA }
    Capa { id: capaB; activa: !ic.usaA }

    component Capa: Item {
        id: capa
        property string forma: ""
        property string estilo: ""
        property string tono: "oscuro"
        property bool activa: false
        anchors.fill: parent
        opacity: activa ? 1 : 0
        visible: opacity > 0.001
        scale: activa ? 1 : 0.88
        Behavior on opacity { NumberAnimation { duration: ic.duracionCambio; easing.type: Easing.InOutCubic } }
        Behavior on scale { NumberAnimation { duration: ic.duracionCambio; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

        readonly property bool original: forma === "original"
        readonly property bool vidrio: ic.enmarcado && !original && estilo === "transparente" && ic.fondoTextura !== null
        readonly property bool recolor: ic.enmarcado && !original && !vidrio && (estilo === "transparente" || estilo === "tintado")
        readonly property string archivo: !ic.enmarcado || !forma ? "" : original ? ic.base + "original/" + ic.nombre + ".png"
            : ic.base + forma + "-" + (recolor || vidrio ? "glifo" : estilo === "oscuro" ? "oscuro" : "normal") + "/" + ic.nombre + ".png"

        Image {
            id: imagen
            anchors.fill: parent
            source: !capa.visible || capa.recolor || capa.vidrio ? "" : ic.enmarcado ? capa.archivo : Quickshell.iconPath(ic.nombre, "application-x-executable")
            sourceSize: Qt.size(Math.round(ic.width * ic.nitidez), Math.round(ic.height * ic.nitidez))
            smooth: true; mipmap: true
        }
        // Transparente (sin vidrio detras) y Tintado: los pinta el shader a partir del glifo.
        Image { id: glifo; visible: false; source: capa.visible && (capa.recolor || capa.vidrio) ? capa.archivo : ""; sourceSize: imagen.sourceSize; smooth: true; mipmap: true }
        ShaderEffect {
            anchors.fill: parent
            visible: capa.recolor
            property real modo: capa.estilo !== "tintado" ? 0 : capa.tono === "claro" ? 2 : 1
            property color acento: Estilo.colorTinte
            Behavior on acento { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: ic.duracionCambio } }
            property variant fuente: glifo
            fragmentShader: Qt.resolvedUrl("estilo-icono.frag.qsb")
        }
        // Transparente con vidrio detras: liquid glass que dobla lo de atras.
        ShaderEffect {
            anchors.fill: parent
            visible: capa.vidrio
            property variant fondo: ic.fondoTextura
            property variant glifo: glifo
            property vector4d zona: Qt.vector4d(ic.zonaFondo.x / ic.tamFondo.width, ic.zonaFondo.y / ic.tamFondo.height,
                                                ic.zonaFondo.width / ic.tamFondo.width, ic.zonaFondo.height / ic.tamFondo.height)
            property real tam: ic.width
            property real cuerpo: 940 / 1024
            property real forma: ({ squircle: 0, circulo: 1, redondeado: 2 })[capa.forma] ?? 0
            fragmentShader: Qt.resolvedUrl("vidrio-icono.frag.qsb")
        }

        // Brillo especular en tiempo real. Luz desde la esquina superior izquierda (y su opuesta);
        // con el puntero encima, la luz lo sigue por el borde.
        ShaderEffect {
            anchors.fill: parent
            visible: ic.enmarcado && !capa.original && fuerza > 0.002
            property real tam: ic.width
            property real cuerpo: 940 / 1024
            property vector2d luz: Qt.vector2d(ic.lx, ic.ly)
            property real fuerza: ic.nivelVisto * ic.realce
            property real forma: ({ squircle: 0, circulo: 1, redondeado: 2 })[capa.forma] ?? 0
            property variant fuente: muestra
            fragmentShader: Qt.resolvedUrl("brillo-icono.frag.qsb")
        }
        // Copia oculta: el shader lee de aqui si el borde es claro. No puede leer de lo que lo contiene
        // en una capa (se leeria a si mismo: el hilo de dibujo se caia, SIGSEGV).
        Image {
            id: muestra
            visible: false
            source: !capa.visible ? "" : capa.recolor || capa.vidrio ? ic.base + capa.forma + "-oscuro/" + ic.nombre + ".png" : imagen.source
            sourceSize: Qt.size(64, 64)
        }
    }
}
