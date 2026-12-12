import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Clima iOS: copia del widget del clima de jaxparrow07/liquidglass-kde-widgets.
//   P  pequeño: ciudad con la flecha de ubicacion, temperatura grande y fina, icono con maxima y
//      minima a la derecha, y abajo Precipitacion y Viento.
//   M  ancho: ciudad y temperatura a la izquierda, icono, estado y M/m a la derecha; las proximas
//      horas debajo.
//   G  grande: lo de M, separador, las horas, separador y los dias con su barra de rango.
// Vidrio: iconos monocromos; solido: degradado segun el tiempo (despejado, nublado, lluvia,
// tormenta, nieve, niebla, de noche) e iconos a color. Datos: wttr.in (Datos.qml), tramos de 3 h y
// tres dias, que es lo que da.
Item {
    id: c
    property var ios: Ios.base
    property string tamano: "M"
    property string material
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var cl: Datos.clima
    readonly property bool ancho: width >= height * 2
    readonly property bool chico: !ancho && Math.min(width, height) < 350
    readonly property real et: Math.max(10, Math.round(Math.min(height, 350) * 0.065))                       // labelSize
    readonly property real etG: Math.max(10, Math.round(Math.min(Math.min(height, width / 2), 350) * 0.065))  // bigLabelSize
    readonly property color tx: c.ios.climaTexto
    readonly property string temp: cl ? cl.temp + "°" : "--°"
    readonly property string ciudad: cl ? cl.ciudad : "Clima"
    readonly property string icono: cl ? Datos.iconoApple(cl.codigo, cl.noche) : "cloudy"
    readonly property string maxMin: cl ? "M:" + cl.max + "°  m:" + cl.min + "°" : ""
    readonly property var grad: c.ios.climaDegradados[cl ? Datos.categoriaClima(cl.codigo, cl.noche) : "clear"]
    readonly property bool doce: !!Estilo.valor("reloj12")

    Tarjeta {
ios: c.ios

        anchors.fill: parent
        fondo: c.fondo; gx: c.gx; gy: c.gy
        solido: c.grad[0]; solidoAbajo: c.grad[1]

        // ---- P ----
        Item {
            visible: c.chico
            anchors { fill: parent; margins: Math.round(c.height * 0.09) }
            Row {
                id: ciudadP
                spacing: Math.round(c.et * 0.25)
                Text { text: c.ciudad; color: c.tx; font { family: c.ios.letra; pixelSize: Math.round(c.et * 1.1); weight: Font.Medium } }
                Image {
                    visible: !c.ios.vidrioClaro
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(c.et * 0.85); height: width
                    source: c.ios.recurso("clima/location.png"); smooth: true; mipmap: true
                }
            }
            Text { anchors.top: ciudadP.bottom; text: c.temp; color: c.tx; font { family: c.ios.letra; pixelSize: c.et * 4; weight: Font.Thin } }
            IconoClima { id: iconoP; anchors { top: parent.top; right: parent.right } nombre: c.icono; tam: c.et * 3 }
            Column {
                anchors { top: iconoP.bottom; topMargin: Math.round(c.et * 0.3); right: parent.right }
                spacing: Math.round(c.et * 0.15)
                Text { text: "↑ " + (c.cl ? c.cl.max + "°" : "--"); color: c.tx; font { family: c.ios.letra; pixelSize: c.et } }
                Text { text: "↓ " + (c.cl ? c.cl.min + "°" : "--"); color: c.tx; opacity: 0.70; font { family: c.ios.letra; pixelSize: c.et } }
            }
            Column {
                anchors { left: parent.left; bottom: parent.bottom }
                readonly property real t: Math.round(c.et * 0.88)
                Text { text: "Precipitación"; color: c.tx; font { family: c.ios.letra; pixelSize: parent.t; weight: Font.Medium } }
                Text { visible: text !== ""; text: c.cl ? c.cl.lluvia || "" : ""; color: c.tx; opacity: 0.55; font { family: c.ios.letra; pixelSize: parent.t } }
                Item { width: 1; height: Math.round(c.et * 0.35) }
                Text { text: "Viento"; color: c.tx; font { family: c.ios.letra; pixelSize: parent.t; weight: Font.Medium } }
                Text { text: c.cl ? c.cl.viento + " km/h " + c.cl.vientoDir : "--"; color: c.tx; opacity: 0.55; font { family: c.ios.letra; pixelSize: parent.t } }
            }
        }

        // ---- M ----
        Item {
            visible: c.ancho
            anchors { fill: parent; margins: Math.round(c.height * 0.09) }
            Cabecera { id: cabM; width: parent.width; height: parent.height * 0.50; t: c.et }
            Horas { anchors.top: cabM.bottom; width: parent.width; height: parent.height - cabM.height; t: c.et }
        }

        // ---- G ----
        Item {
            id: g
            visible: !c.chico && !c.ancho
            anchors { fill: parent; margins: Math.round(c.height * 0.06) }
            readonly property real sep: Math.round(height * 0.02)
            Cabecera { id: cabG; width: parent.width; height: g.height * 0.30; t: c.etG }
            Rectangle { id: s1; anchors { top: cabG.bottom; topMargin: g.sep } width: parent.width; height: 1; color: c.ios.climaSeparador }
            Horas { id: horasG; anchors { top: s1.bottom; topMargin: g.sep } width: parent.width; height: g.height * 0.22; t: c.etG }
            Rectangle { id: s2; anchors { top: horasG.bottom; topMargin: g.sep } width: parent.width; height: 1; color: c.ios.climaSeparador }
            Dias { anchors { top: s2.bottom; topMargin: g.sep; bottom: parent.bottom } width: parent.width; t: c.etG }
        }
    }

    component IconoClima: Image {
        property string nombre: "cloudy"
        property real tam: 48
        width: tam; height: tam
        source: c.ios.recurso("clima/" + c.ios.climaIconos + "/" + nombre + ".png")
        fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true
    }
    // Ciudad y temperatura a la izquierda; icono, estado y M/m a la derecha.
    component Cabecera: Item {
        id: cb
        property real t: 14
        Column {
            Text { text: c.ciudad; color: c.tx; font { family: c.ios.letra; pixelSize: Math.round(cb.t * 1.15); weight: Font.Medium } }
            Text { text: c.temp; color: c.tx; font { family: c.ios.letra; pixelSize: Math.round(cb.t * 3.5); weight: Font.Thin } }
        }
        Column {
            anchors.right: parent.right
            spacing: Math.round(cb.t * 0.3)
            IconoClima { anchors.right: parent.right; nombre: c.icono; tam: cb.t * 3 }
            Text { anchors.right: parent.right; text: c.cl ? c.cl.estado : ""; color: c.tx; font { family: c.ios.letra; pixelSize: cb.t; weight: Font.Medium } }
            Text { anchors.right: parent.right; text: c.maxMin; color: c.tx; opacity: 0.70; font { family: c.ios.letra; pixelSize: cb.t; weight: Font.Medium } }
        }
    }
    // HourlyForecast: hora, icono y temperatura, repartidos a lo ancho.
    component Horas: Item {
        id: hs
        property real t: 14
        readonly property var l: c.cl ? c.cl.horas : []
        readonly property real fs: t * 0.85
        Repeater {
            model: hs.l.length
            Column {
                required property int index
                readonly property var e: hs.l[index]
                x: hs.width / hs.l.length * (index + 0.5) - width / 2
                y: (hs.height - height) / 2
                spacing: Math.round(hs.height * 0.04)
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: parent.e.hora === undefined ? parent.e.h : c.doce ? (parent.e.hora % 12 || 12) + (parent.e.hora < 12 ? " AM" : " PM") : parent.e.h
                    color: c.tx; opacity: 0.70; font { family: c.ios.letra; pixelSize: hs.fs }
                }
                IconoClima {
                    anchors.horizontalCenter: parent.horizontalCenter
                    nombre: Datos.iconoApple(parent.e.codigo, parent.e.hora === undefined ? !!(c.cl && c.cl.noche) : parent.e.hora < 6 || parent.e.hora >= 19)
                    tam: Math.round(hs.height * 0.36)
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.e.t + "°"; color: c.tx; font { family: c.ios.letra; pixelSize: hs.fs } }
            }
        }
    }
    // DailyForecast: dia, icono, minima, barra de rango (sobre el rango de todos los dias) y maxima.
    component Dias: Column {
        id: ds
        property real t: 14
        readonly property var l: c.cl ? c.cl.dias : []
        readonly property real bajo: l.length ? Math.min(...l.map(x => x.min)) : 0
        readonly property real alto: l.length ? Math.max(...l.map(x => x.max)) : 1
        spacing: Math.round(height * 0.02)
        Repeater {
            model: ds.l.length
            Item {
                required property int index
                readonly property var e: ds.l[index]
                readonly property real rango: ds.alto - ds.bajo
                width: ds.width
                height: (ds.height - (ds.l.length - 1) * ds.spacing) / Math.max(1, ds.l.length)
                Text { id: dia; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.13; text: parent.e.nombre; color: c.tx; font { family: c.ios.letra; pixelSize: ds.t; weight: Font.Medium } }
                IconoClima { id: ic; anchors { left: dia.right; leftMargin: parent.width * 0.02; verticalCenter: parent.verticalCenter } nombre: Datos.iconoApple(parent.e.codigo, false); tam: Math.min(parent.height * 0.75, ds.t * 1.8) }
                Text { id: mn; anchors { left: ic.right; leftMargin: parent.width * 0.03; verticalCenter: parent.verticalCenter } width: parent.width * 0.08; horizontalAlignment: Text.AlignRight; text: parent.e.min + "°"; color: c.tx; opacity: 0.70; font { family: c.ios.letra; pixelSize: ds.t } }
                Item {
                    anchors { left: mn.right; leftMargin: parent.width * 0.03; right: mx.left; rightMargin: parent.width * 0.03; verticalCenter: parent.verticalCenter }
                    height: Math.max(4, Math.round(ds.t * 0.35))
                    Rectangle { anchors.fill: parent; radius: height / 2; color: c.ios.climaBarra }
                    Rectangle {
                        height: parent.height; radius: height / 2; color: c.ios.climaRelleno
                        x: parent.parent.rango > 0 ? (parent.parent.e.min - ds.bajo) / parent.parent.rango * parent.width : 0
                        width: parent.parent.rango > 0 ? Math.max(height, (parent.parent.e.max - parent.parent.e.min) / parent.parent.rango * parent.width) : parent.width
                    }
                }
                Text { id: mx; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: parent.width * 0.08; text: parent.e.max + "°"; color: c.tx; font { family: c.ios.letra; pixelSize: ds.t } }
            }
        }
    }
}
