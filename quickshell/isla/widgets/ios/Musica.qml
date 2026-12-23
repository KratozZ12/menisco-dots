import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Musica iOS: copia del widget de musica de jaxparrow07/liquidglass-kde-widgets. Como alli, la
// forma sale de la proporcion del widget:
//   T (tira, 436x100)   BarLayout: caratula, titulo y artista, linea de avance y los tres botones.
//   M (ancho, 436x208)  WideLayout: caratula a la izquierda, titulo, artista y botones centrados,
//                       y el deslizador con los tiempos abajo.
//   A (alto, 208x436)   TallWideLayout: el de iPod / Apple Music; caratula grande arriba, titulo,
//                       artista, botones y deslizador abajo.
//   P y G (cuadrado)    SquareLayout: la caratula de fondo, oscurecida hacia abajo, con el titulo y
//                       los botones encima.
// Vidrio: mucho desenfoque (blurRadius 30) teñido con el color de la caratula; solido: degradado de
// la caratula. Medidas proporcionales al lado, las mismas que alli. Ancho y alto llevan la
// pastilla "Letra" con la letra sincronizada (Letra.qml).
Item {
    id: mu
    property var ios: Ios.base
    property string tamano: "M"
    property string material
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var r: Datos.reproductor
    readonly property string forma: tamano === "T" ? "tira" : tamano === "M" ? "ancho" : tamano === "A" ? "alto" : "cuadrado"
    readonly property string titulo: r && r.trackTitle ? r.trackTitle : "Nada sonando"
    readonly property string artista: r && r.trackArtist ? r.trackArtist : "—"
    property bool muestra: false        // galeria del modo edicion: caratula de muestra (la nota gris)
    readonly property string arte: !muestra && r ? r.trackArtUrl || "" : ""
    readonly property real largo: r && r.lengthSupported ? r.length : 0
    readonly property real pos: r ? r.position : 0
    readonly property bool suena: !!r && r.isPlaying
    readonly property int sentido: Datos.sentidoMusica
    // Letra: la comparten todas las copias (la invisible recibe el clic). Solo en ancho y alto, y si
    // la letra no esta apagada en Ajustes (la misma opcion que la de la isla).
    readonly property bool conLetra: !!Estilo.valor("musicaLetra") && (forma === "ancho" || forma === "alto")
    readonly property bool letra: conLetra && Datos.letraMusica

    // Colores de la caratula, como el muestreo de la referencia (median cut): tinte del vidrio,
    // degradado del solido y el acento del deslizador.
    readonly property var paleta: {
        const l = Datos.coloresCaratula;
        if (!arte || !Datos.arteLocal || !l || !l.length) return null;     // sin caratula, colores de antes no
        const h = c => Math.max(0, c.hslHue), pt = c => c.hslSaturation * (0.3 + 0.7 * (1 - Math.abs(2 * c.hslLightness - 1)));
        let ac = l[0];
        for (const c of l) if (pt(c) > pt(ac)) ac = c;
        const dom = l[0], sec = l.length > 1 ? l[1] : l[0];
        const mono = l.reduce((a, c) => a + c.hslSaturation, 0) / l.length < 0.12;
        if (mono) return {
            tinte: Qt.hsla(0, 0, Math.min(dom.hslLightness, 0.30), 1),
            arriba: Qt.hsla(0, 0, 0.15 + dom.hslLightness * 0.35, 1),
            abajo: Qt.hsla(0, 0, 0.06 + dom.hslLightness * 0.20, 1),
            acento: "#ffffff"
        };
        return {
            tinte: Qt.hsla(h(ac), Math.min(ac.hslSaturation, 0.5), Math.min(ac.hslLightness, 0.30), 1),
            arriba: Qt.hsla(h(dom), Math.max(dom.hslSaturation, 0.30), 0.15 + dom.hslLightness * 0.35, 1),
            abajo: Qt.hsla(h(sec), Math.max(sec.hslSaturation, 0.25), 0.06 + sec.hslLightness * 0.20, 1),
            acento: Qt.hsla(h(ac), Math.max(ac.hslSaturation, 0.55), Math.max(ac.hslLightness, 0.75), 1)
        };
    }
    // El degradado del solido es oscuro siempre: encima, texto claro.
    readonly property color tinta: !mu.ios.vidrio && paleta ? "#ffffff" : mu.ios.texto
    readonly property color acento: paleta ? paleta.acento : tinta
    readonly property color abajo: paleta ? paleta.abajo : "#000000"

    function anterior() { if (r && r.canGoPrevious) { Datos.sentidoMusica = -1; r.previous(); } }
    function siguiente() { if (r && r.canGoNext) { Datos.sentidoMusica = 1; r.next(); } }
    function pausa() { if (r) r.togglePlaying(); }
    function buscar(s) { if (r && r.canSeek) r.position = s; }

    Tarjeta {
ios: mu.ios

        anchors.fill: parent
        fondo: mu.fondo; gx: mu.gx; gy: mu.gy
        tinte: mu.paleta ? mu.paleta.tinte : mu.ios.tinte
        tinteAlfa: mu.paleta ? Math.max(mu.ios.tinteAlfa, 0.15) : mu.ios.tinteAlfa
        solido: mu.paleta ? mu.paleta.arriba : mu.ios.fondoSolido
        solidoAbajo: mu.paleta ? mu.paleta.abajo : "transparent"
        oscurecer: mu.letra && mu.forma === "alto" ? Qt.vector4d(mu.abajo.r, mu.abajo.g, mu.abajo.b, 0.55) : Qt.vector4d(0, 0, 0, 0)
        Loader {
            anchors.fill: parent
            sourceComponent: ({ tira: cTira, ancho: cAncho, alto: cAlto, cuadrado: cCuadrado })[mu.forma]
        }
    }

    // ---- T: BarLayout ----
    Component {
        id: cTira
        Item {
            id: ly
            readonly property real hh: height
            readonly property real pad: Math.round(hh * 0.12)
            Caratula {
                id: car
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: ly.pad }
                width: height; radio: Math.round(height * 0.12)
                url: mu.arte; tinta: mu.tinta; sentido: mu.sentido
            }
            Item {
                anchors { left: car.right; leftMargin: ly.pad; right: ctl.left; rightMargin: Math.round(ly.pad * 0.5); top: parent.top; bottom: parent.bottom; topMargin: ly.pad; bottomMargin: ly.pad }
                Column {
                    width: parent.width; spacing: 1
                    Marquesina { width: parent.width; height: Math.round(ly.hh * 0.26) + 2; text: mu.titulo; tam: Math.max(8, Math.round(ly.hh * 0.19)); peso: Font.DemiBold; color: mu.tinta; familia: mu.ios.letra; desplazar: false }
                    Marquesina { width: parent.width; height: Math.max(8, Math.round(ly.hh * 0.15)) + 2; text: mu.artista; tam: Math.max(6, Math.round(ly.hh * 0.14)); peso: Font.Medium; color: mu.tinta; alfa: 0.55; familia: mu.ios.letra; desplazar: false }
                }
                Item {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 3
                    Rectangle { anchors.fill: parent; radius: 1.5; color: mu.tinta; opacity: 0.15 }
                    Rectangle {
                        width: mu.largo > 0 ? parent.width * Math.min(1, mu.pos / mu.largo) : 0
                        height: 3; radius: 1.5; color: mu.acento; opacity: 0.8
                        Behavior on width { NumberAnimation { duration: 200 } }
                    }
                }
            }
            Controles { id: ctl; anchors { right: parent.right; rightMargin: ly.pad; verticalCenter: parent.verticalCenter } tam: Math.max(14, Math.round(ly.hh * 0.28)); spacing: Math.round(ly.hh * 0.08) }
        }
    }

    // ---- M: WideLayout ----
    Component {
        id: cAncho
        Item {
            id: ly
            readonly property real s: height
            readonly property real m: Math.round(s * 0.08)
            Item {
                anchors { fill: parent; margins: ly.m }
                opacity: mu.letra ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Deslizador {
                    id: des
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    pos: mu.pos; largo: mu.largo; relleno: mu.acento; tinta: mu.tinta; familia: mu.ios.letra
                    tam: Math.max(9, Math.round(ly.s * 0.046))
                    onBuscar: s => mu.buscar(s)
                }
                Item {
                    anchors { top: parent.top; left: parent.left; right: parent.right; bottom: des.top; bottomMargin: Math.round(ly.s * 0.03) }
                    Caratula {
                        id: car
                        anchors { top: parent.top; left: parent.left; bottom: parent.bottom }
                        width: height; radio: Math.round(height * 0.08)
                        url: mu.arte; tinta: mu.tinta; sentido: mu.sentido
                    }
                    Item {
                        anchors { top: parent.top; bottom: parent.bottom; left: car.right; leftMargin: ly.m; right: parent.right }
                        Column {
                            anchors.centerIn: parent
                            width: parent.width
                            spacing: Math.round(ly.s * 0.03)
                            Column {
                                width: parent.width; spacing: 2
                                Marquesina { width: parent.width; height: Math.round(ly.s * 0.09) + 4; text: mu.titulo; tam: Math.max(11, Math.round(ly.s * 0.081)); peso: Font.DemiBold; color: mu.tinta; familia: mu.ios.letra; alineacion: Text.AlignHCenter }
                                Marquesina { width: parent.width; height: Math.max(11, Math.round(ly.s * 0.059)) + 4; text: mu.artista; tam: Math.max(9, Math.round(ly.s * 0.059)); peso: Font.Medium; color: mu.tinta; alfa: 0.55; familia: mu.ios.letra; alineacion: Text.AlignHCenter }
                            }
                            Controles { anchors.horizontalCenter: parent.horizontalCenter; tam: Math.max(20, Math.round(ly.s * 0.136)); spacing: Math.round(ly.s * 0.06) }
                        }
                    }
                }
            }
            Letra {
                anchors { fill: parent; margins: ly.m; topMargin: pastilla.height + 2 * ly.m }
                opacity: mu.letra ? 1 : 0
                scale: mu.letra ? 1 : 0.96
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                tam: Math.max(12, Math.round(ly.s * 0.077)); familia: mu.ios.letra; tinta: mu.tinta
                onBuscar: s => mu.buscar(s)
            }
            Pastilla {
                id: pastilla
                visible: mu.conLetra
                anchors { top: parent.top; right: parent.right; margins: ly.m }
                lado: ly.s; alto: Math.round(ly.s * 0.09); icono: Math.round(ly.s * 0.0726); letra: Math.max(8, Math.round(ly.s * 0.05))
            }
        }
    }

    // ---- A: TallWideLayout (iPod / Apple Music) ----
    // Con la letra: caratula, titulo y deslizador se desvanecen, la letra ocupa lo de arriba y los
    // botones bajan al pie con la pastilla encima; el fondo se oscurece hacia abajo.
    Component {
        id: cAlto
        Item {
            id: ly
            readonly property real s: width
            readonly property real m: Math.round(s * 0.08)
            readonly property real altoInfo: Math.round(s * 0.08) + 4 + 2 + Math.max(10, Math.round(s * 0.055)) + 4 + 2
            Item {
                anchors { fill: parent; margins: ly.m }
                opacity: mu.letra ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Caratula {
                    id: car
                    anchors { top: parent.top; left: parent.left; right: parent.right }
                    height: width; radio: Math.round(width * 0.08)
                    url: mu.arte; tinta: mu.tinta; sentido: mu.sentido
                }
                Column {
                    anchors { top: car.bottom; topMargin: Math.round(ly.s * 0.03); left: parent.left; right: parent.right }
                    spacing: 2
                    Marquesina { width: parent.width; height: Math.round(ly.s * 0.08) + 4; text: mu.titulo; tam: Math.max(11, Math.round(ly.s * 0.065)); peso: Font.DemiBold; color: mu.tinta; familia: mu.ios.letra }
                    Marquesina { width: parent.width; height: Math.max(10, Math.round(ly.s * 0.055)) + 4; text: mu.artista; tam: Math.max(9, Math.round(ly.s * 0.05)); peso: Font.Medium; color: mu.tinta; alfa: 0.55; familia: mu.ios.letra }
                }
                Deslizador {
                    id: des
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    pos: mu.pos; largo: mu.largo; relleno: mu.acento; tinta: mu.tinta; familia: mu.ios.letra
                    tam: Math.max(8, Math.round(ly.s * 0.038))
                    onBuscar: s => mu.buscar(s)
                }
            }
            Letra {
                anchors { top: parent.top; left: parent.left; right: parent.right; bottom: pastilla.top; topMargin: 2 * ly.m; leftMargin: ly.m; rightMargin: ly.m; bottomMargin: Math.round(ly.s * 0.04) }
                opacity: mu.letra ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                tam: Math.max(10, Math.round(ly.s * 0.077)); familia: mu.ios.letra; tinta: mu.tinta
                onBuscar: s => mu.buscar(s)
            }
            Pastilla {
                id: pastilla
                visible: mu.conLetra
                anchors.right: parent.right; anchors.rightMargin: ly.m
                y: mu.letra ? ctl.y - Math.round(ly.s * 0.04) - height : ly.m + (ly.width - 2 * ly.m) + Math.round(ly.s * 0.03) + ly.altoInfo
                Behavior on y { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                lado: ly.s; alto: Math.round(ly.s * 0.075); icono: Math.round(ly.s * 0.0528); letra: Math.max(7, Math.round(ly.s * 0.038))
            }
            Controles {
                id: ctl
                anchors.horizontalCenter: parent.horizontalCenter
                y: mu.letra ? ly.height - ly.m - height : ly.height - ly.m - des.implicitHeight - Math.round(ly.s * 0.03) - height
                Behavior on y { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                tam: Math.max(15, Math.round(ly.s * 0.102)); spacing: Math.round(ly.s * 0.08)
            }
        }
    }

    // ---- P y G: SquareLayout (caratula de fondo) ----
    Component {
        id: cCuadrado
        Item {
            id: ly
            readonly property real s: Math.min(width, height)
            readonly property real m: Math.round(s * 0.08)
            // La caratula con su velo, recortada con la misma silueta squircle del vidrio.
            Item {
                id: arteFondo
                anchors.fill: parent
                visible: mu.arte !== ""
                Image { anchors.fill: parent; source: mu.arte; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true; mipmap: true; sourceSize: Qt.size(512, 512) }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.35) }
                        GradientStop { position: 0.35; color: Qt.rgba(0, 0, 0, 0.45) }
                        GradientStop { position: 0.85; color: Qt.rgba(0, 0, 0, 0.90) }
                        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.97) }
                    }
                }
            }
            ShaderEffect {
                anchors.fill: parent
                visible: mu.arte !== "" && width >= 1 && height >= 1
                fragmentShader: Qt.resolvedUrl("recorte.frag.qsb")
                property variant source: ShaderEffectSource { sourceItem: mu.arte !== "" && ly.width >= 1 && ly.height >= 1 ? arteFondo : null; hideSource: true }
                property size size: Qt.size(Math.max(1, width), Math.max(1, height))
                property real radius: mu.ios.radio
                property real roundness: mu.ios.redondez
            }
            Text {
                visible: mu.arte === ""
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: ly.s * 0.12 }
                text: "music_note"; color: mu.tinta; opacity: 0.30
                font { family: "Material Symbols Rounded"; pixelSize: Math.round(ly.s * 0.30) }
                font.variableAxes: { "FILL": 1 }
            }
            readonly property color sobre: mu.arte !== "" ? "#ffffff" : mu.tinta
            Item {
                anchors { fill: parent; margins: ly.m }
                Column {
                    anchors { left: parent.left; right: parent.right; bottom: ctl.top; bottomMargin: Math.round(ly.s * 0.04) }
                    spacing: 2
                    Marquesina { width: parent.width; height: Math.round(ly.s * 0.0735) + 4; text: mu.titulo; tam: Math.max(13, Math.round(ly.s * 0.0683)); peso: Font.DemiBold; color: ly.sobre; familia: mu.ios.letra; alineacion: Text.AlignHCenter }
                    Marquesina { width: parent.width; height: Math.max(13, Math.round(ly.s * 0.0504)) + 4; text: mu.artista; tam: Math.max(9, Math.round(ly.s * 0.0494)); peso: Font.Medium; color: ly.sobre; alfa: 0.55; familia: mu.ios.letra; alineacion: Text.AlignHCenter }
                }
                Controles { id: ctl; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } color: ly.sobre; tam: Math.max(20, Math.round(ly.s * 0.11)); spacing: Math.round(ly.s * 0.08) }
            }
        }
    }

    // Pastilla "Letra": abre y cierra la letra. Blanca al 30 %; abierta, del tinte de la caratula.
    component Pastilla: Rectangle {
        property real lado: 200
        property real alto: 18
        property real icono: 14
        property real letra: 10
        width: filaP.width + Math.round(lado * 0.08)
        height: alto
        radius: height / 2
        color: mu.letra ? (mu.paleta ? mu.paleta.tinte : Qt.rgba(1, 1, 1, 0.35)) : Qt.rgba(1, 1, 1, 0.30)
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: 280 } }
        Row {
            id: filaP
            anchors.centerIn: parent
            spacing: Math.round(parent.lado * 0.025)
            Icono { anchors.verticalCenter: parent.verticalCenter; width: parent.parent.icono; height: width; nombre: "lyrics"; color: "#ffffff" }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Letra"; color: "#ffffff"; font { family: mu.ios.letra; pixelSize: parent.parent.letra; weight: Font.Medium } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Datos.letraMusica = !Datos.letraMusica }
    }

    // Anterior, pausa/reproducir y siguiente; atenuados al 30 % si el reproductor no lo permite.
    component Controles: Row {
        id: ct
        property real tam: 24
        property color color: mu.tinta
        Boton { icono: "previous"; tam: ct.tam; color: ct.color; opacity: mu.r && mu.r.canGoPrevious ? 1 : 0.3; onPulsado: mu.anterior() }
        Boton { icono: mu.suena ? "pause" : "play"; tam: ct.tam; color: ct.color; opacity: mu.r && (mu.r.canPlay || mu.r.canPause) ? 1 : 0.3; onPulsado: mu.pausa() }
        Boton { icono: "next"; tam: ct.tam; color: ct.color; opacity: mu.r && mu.r.canGoNext ? 1 : 0.3; onPulsado: mu.siguiente() }
    }
}
