import QtQuick
import Quickshell
import qs
import qs.widgets
import qs.widgets.estilos
import "ciudades.js" as Ciudades

// Reloj iOS: los relojes de jaxparrow07/liquidglass-kde-widgets. La esfera se elige por widget en el
// modo edicion (clave "esfera" del widget); sin elegir, la de siempre segun el tamaño (P digital,
// M digital con ciudad, G clasico).
//   digital   clock-digital: cifras en Barlow Condensed y el anillo de 60 marcas con estela; en
//             ancho, city-digital con la ciudad del clima arriba y la fecha abajo.
//   clasico   clock-analog: esfera redonda con numeros y marcas.
//   sencillo  clock-analog-2: esfera redonda con doce barras, sin numeros.
//   cuartos   clock-analog-3: marcas que siguen el borde del squircle, numeros 12, 3, 6 y 9.
//   vidrio    clock-glass-text: las cifras son el vidrio (RelojVidrio.qml), sin tarjeta.
//   mundo     city-1 y mundo2 city-2: hasta cuatro ciudades (Mundo.qml).
//   ciudad    city-3: una ciudad en la esfera de cuartos con su codigo y diferencia; en ancho,
//             city-digital con esa ciudad.
// Las ciudades, en la clave "ciudades" (husos IANA); sin elegir, las de la referencia. Todo avanza
// de segundo en segundo (la referencia barre a 60 fps; aqui no, por consumo) y solo a la vista.
Item {
    id: rl
    property var ios: Ios.base
    property string tamano: "P"
    property string material
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    property string esfera: ""
    property var ciudades: []
    readonly property var zonas: ciudades && ciudades.length ? ciudades.slice(0, 4) : ["America/Los_Angeles", "Europe/London", "Asia/Tokyo", "Australia/Sydney"]
    readonly property string modo: esfera || (tamano === "G" ? "clasico" : "digital")
    SystemClock { id: seg; precision: SystemClock.Seconds; enabled: rl.visible }
    readonly property date f: seg.date
    readonly property bool doce: !!Estilo.valor("reloj12")
    readonly property real lado: Math.min(width, height)
    readonly property bool ancho: width >= height * 1.8
    readonly property string ciudadLocal: Datos.clima && Datos.clima.ciudad ? Datos.clima.ciudad : ""
    // La ciudad de las esferas de una sola (ciudad): la primera de la lista.
    readonly property string zona: zonas[0]
    readonly property date fz: Datos.horaEn(zona, f)
    readonly property string codigoZona: Ciudades.buscar(zona).codigo
    readonly property string desfaseZona: {
        const o = Datos.zonas[zona];
        if (o === undefined) return "";
        const rel = (o + f.getTimezoneOffset()) / 60, ab = Math.abs(rel);
        return (rel > 0 ? "+" : rel < 0 ? "-" : "") + (ab % 1 === 0 ? ab : ab.toFixed(2).replace(/0+$/, "")) + " h";
    }
    function hora(t) { return (t.getHours() % 12 + t.getMinutes() / 60) / 12 * 360; }
    function minuto(t) { return (t.getMinutes() + t.getSeconds() / 60) / 60 * 360; }
    readonly property color tintaAnalogica: rl.ios.vidrio ? rl.ios.texto : (rl.ios.solidoClaro ? "#1A1B1E" : "#ffffff")

    Tarjeta {
ios: rl.ios

        anchors.fill: parent
        visible: rl.modo !== "vidrio"
        fondo: rl.fondo; gx: rl.gx; gy: rl.gy
        // clasico, sencillo y los del mundo: tarjeta siempre oscura en solido (opaqueBackground).
        solido: ["clasico", "sencillo", "mundo", "mundo2"].includes(rl.modo) ? "#1A1B1E" : rl.ios.fondoSolido

        // ---- digital (y ciudad en ancho) ----
        Loader {
            anchors.fill: parent
            active: rl.modo === "digital" || (rl.modo === "ciudad" && rl.ancho)
            sourceComponent: Item {
                readonly property bool deCiudad: rl.modo === "ciudad"
                readonly property date t: deCiudad ? rl.fz : rl.f
                Marcas {
                    anchors.fill: parent
                    radio: rl.ios.radio; redondez: rl.ios.redondez
                    base: rl.ios.marcaAlfa; color: rl.ios.texto
                    segundo: rl.f.getSeconds() * 6
                }
                Digitos { anchors.centerIn: parent; t: parent.t; tam: rl.lado * 0.60; disponible: Math.max(40, rl.width - 2 * rl.lado * 0.15) }
                Text {
                    visible: rl.ancho
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: rl.lado * 0.13 }
                    text: parent.deCiudad ? rl.codigoZona : (rl.ciudadLocal || "Hora local").slice(0, 3).toUpperCase()
                    color: rl.ios.texto; opacity: rl.ios.cifraAlfa * 0.55
                    font { family: rl.ios.letraRedonda; pixelSize: Math.max(8, rl.lado * 0.085); weight: Font.Medium }
                }
                Text {
                    visible: rl.ancho
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: rl.lado * 0.13 }
                    text: parent.deCiudad ? rl.desfaseZona : Datos.diasCortos[rl.f.getDay()] + " " + rl.f.getDate()
                    color: rl.ios.texto; opacity: rl.ios.cifraAlfa * 0.55
                    font { family: rl.ios.letraRedonda; pixelSize: Math.max(8, rl.lado * 0.085); weight: Font.Medium }
                }
            }
        }

        // ---- clasico y sencillo ----
        Loader {
            active: rl.modo === "clasico" || rl.modo === "sencillo"
            anchors.centerIn: parent
            width: rl.lado * 0.84; height: width
            sourceComponent: CaraReloj {
                marcas: rl.modo === "clasico" ? "perimetro" : "barras"
                numeros: rl.modo === "clasico"
                disco: rl.ios.esfera
                tinta: rl.tintaAnalogica
                numerosAlfa: rl.ios.vidrio ? 0.85 : 1.0
                manoAlfa: rl.ios.vidrio ? 0.92 : 1.0
                barrasAlfa: 0.75
                letra: rl.ios.letraRedonda
                hora: rl.hora(rl.f); minuto: rl.minuto(rl.f); segundo: rl.f.getSeconds() * 6
            }
        }

        // ---- cuartos (y ciudad en cuadrado) ----
        Loader {
            anchors.fill: parent
            active: rl.modo === "cuartos" || (rl.modo === "ciudad" && !rl.ancho)
            sourceComponent: Cuartos {
                t: rl.modo === "ciudad" ? rl.fz : rl.f
                codigo: rl.modo === "ciudad" ? rl.codigoZona : ""
                desfase: rl.modo === "ciudad" ? rl.desfaseZona : ""
            }
        }

        // ---- mundo ----
        Loader {
            anchors.fill: parent
            active: rl.modo === "mundo" || rl.modo === "mundo2"
            sourceComponent: Mundo {
ios: rl.ios
 zonas: rl.zonas; f: rl.f; numeros: rl.modo === "mundo" }
        }
    }

    Loader {
        anchors.fill: parent
        active: rl.modo === "vidrio"
        sourceComponent: RelojVidrio {
ios: rl.ios
 fondo: rl.fondo; gx: rl.gx; gy: rl.gy; f: rl.f }
    }

    // DigitalTime: horas, dos puntos redondos y minutos, interletrado -3 %, al 55 % en vidrio.
    component Digitos: Row {
        id: dg
        property date t: new Date()
        property real tam: 48
        property real disponible: 0
        readonly property string hh: rl.doce ? String(t.getHours() % 12 || 12) : String(t.getHours()).padStart(2, "0")
        readonly property string mm: String(t.getMinutes()).padStart(2, "0")
        TextMetrics { id: mH; font { family: rl.ios.letraDigital; pixelSize: dg.tam; weight: Font.Medium; letterSpacing: -dg.tam * 0.03 } text: dg.hh }
        TextMetrics { id: mM; font { family: rl.ios.letraDigital; pixelSize: dg.tam; weight: Font.Medium; letterSpacing: -dg.tam * 0.03 } text: dg.mm }
        readonly property real natural: mH.width + mM.width + Math.max(3, Math.round(tam * 0.10)) + 2 * tam * 0.10
        readonly property real cifra: disponible > 0 && natural > disponible ? tam * disponible / natural : tam
        readonly property real punto: Math.max(3, Math.round(cifra * 0.10))
        spacing: cifra * 0.10
        Text { id: tH; anchors.verticalCenter: parent.verticalCenter; text: dg.hh; color: rl.ios.texto; opacity: rl.ios.cifraAlfa; font { family: rl.ios.letraDigital; pixelSize: dg.cifra; weight: Font.Medium; letterSpacing: -dg.cifra * 0.03 } }
        Item {
            width: dg.punto; height: tH.height
            anchors.verticalCenter: parent.verticalCenter
            Column {
                anchors.centerIn: parent
                spacing: dg.punto * 1.4
                Repeater { model: 2; Rectangle { width: dg.punto; height: width; radius: width / 2; color: rl.ios.texto; opacity: rl.ios.cifraAlfa; antialiasing: true } }
            }
        }
        Text { anchors.verticalCenter: parent.verticalCenter; text: dg.mm; color: rl.ios.texto; opacity: rl.ios.cifraAlfa; font { family: rl.ios.letraDigital; pixelSize: dg.cifra; weight: Font.Medium; letterSpacing: -dg.cifra * 0.03 } }
    }

    // clock-analog-3 / city-3: marcas por el borde del squircle (las de las horas, largas), numeros
    // 12, 3, 6 y 9 a 0.64 r, agujas un 15 % mas largas que en la redonda; city-3 añade el codigo de la
    // ciudad sobre el eje y la diferencia horaria debajo.
    component Cuartos: Item {
        id: cu
        property date t: new Date()
        property string codigo: ""
        property string desfase: ""
        readonly property real rr: Math.min(width, height) / 2
        readonly property real fr: rr * 0.84
        readonly property real largoMin: fr * 0.915 * 1.15
        readonly property color mano: Qt.alpha(rl.ios.texto, rl.ios.vidrio ? 0.92 : 1.0)
        Marcas {
            anchors.fill: parent
            horas: true
            radio: rl.ios.radio; redondez: rl.ios.redondez
            base: rl.ios.vidrio ? 0.24 : 0.30; alfaHora: rl.ios.vidrio ? 0.85 : 1.0
            color: rl.ios.texto
        }
        Repeater {
            model: [12, 3, 6, 9]
            Text {
                required property int modelData
                readonly property real a: (modelData % 12) / 12 * 2 * Math.PI
                x: cu.width / 2 + Math.sin(a) * cu.fr * 0.64 - width / 2
                y: cu.height / 2 - Math.cos(a) * cu.fr * 0.64 - height / 2
                text: modelData
                color: rl.ios.texto; opacity: rl.ios.vidrio ? 0.85 : 1.0
                font { family: rl.ios.letraRedonda; pixelSize: Math.max(10, cu.fr * 0.238); weight: Font.Medium }
            }
        }
        Text {
            visible: cu.codigo !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            y: cu.height / 2 - cu.fr * 0.40 - height / 2
            text: cu.codigo
            color: rl.ios.texto; opacity: (rl.ios.vidrio ? 0.55 : 1.0) * 0.55
            font { family: rl.ios.letraRedonda; pixelSize: Math.max(7, cu.fr * 0.165); weight: Font.Medium }
        }
        Text {
            visible: cu.desfase !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            y: cu.height / 2 + cu.fr * 0.40 - height / 2
            text: cu.desfase
            color: rl.ios.texto; opacity: (rl.ios.vidrio ? 0.55 : 1.0) * 0.55
            font { family: rl.ios.letraRedonda; pixelSize: Math.max(7, cu.fr * 0.165); weight: Font.Medium }
        }
        Aguja { rad: cu.fr; color: cu.mano; largo: cu.largoMin * 0.65; angulo: rl.hora(cu.t) }
        Aguja { rad: cu.fr; color: cu.mano; largo: cu.largoMin; angulo: rl.minuto(cu.t) }
        Rectangle { anchors.centerIn: parent; width: cu.fr * 0.10; height: width; radius: width / 2; color: cu.mano }
        Rectangle {
            readonly property real g: Math.max(1, cu.rr * 0.014 * 1.3 * 0.84)
            width: g; height: cu.rr * 0.9 + cu.rr * 0.126
            x: cu.width / 2 - g / 2; y: cu.height / 2 - cu.rr * 0.9
            color: "#F6A029"; antialiasing: true
            transform: Rotation { origin.x: Math.max(1, cu.rr * 0.014 * 1.3 * 0.84) / 2; origin.y: cu.rr * 0.9; angle: cu.t.getSeconds() * 6 }
        }
        Rectangle { anchors.centerIn: parent; width: cu.fr * 0.07; height: width; radius: width / 2; color: "#F6A029" }
    }
}
