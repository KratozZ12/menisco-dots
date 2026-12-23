import QtQuick
import Quickshell
import Quickshell.Io

// Detalle de la fila elegida (Ajustes > Lanzador > Resultados: "Con vista previa"). Cambia al
// moverse por la lista. Solo muestra datos reales: las acciones de una app son las de su .desktop.
Item {
    id: v
    required property var lz
    property var datos: null
    readonly property string tipo: datos ? datos.tipo : ""
    readonly property var app: tipo === "app" ? datos.entrada : null
    readonly property var accion: tipo === "accion" ? datos.accion : null
    readonly property bool esTema: !!accion && accion.id === "tema"
    readonly property color tono: accion ? Estilo.tono(accion.id) : tipo === "timer" || tipo === "timerFin" ? Estilo.tono("temporizador") : Estilo.texto2

    implicitHeight: col.implicitHeight + 40

    // ---- Archivo: tipo, tamano y fecha (stat + file) ----
    property var infoArchivo: null      // { mime, bytes, fecha }
    readonly property string ruta: tipo === "archivo" ? datos.ruta : ""
    readonly property bool esImagen: /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(ruta)
    onRutaChanged: {
        infoArchivo = null;
        if (ruta) { leerArchivo.command = ["sh", "-c", "stat -c '%s %Y' -- \"$1\"; file -b --mime-type -- \"$1\"", "sh", ruta]; leerArchivo.running = true; }
    }
    Process {
        id: leerArchivo
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n"), s = (l[0] || "").split(" ");
                v.infoArchivo = { bytes: +s[0], fecha: new Date(+s[1] * 1000), mime: l[1] || "" };
            }
        }
    }
    function tamano(b) {
        if (!(b >= 0)) return "";
        const u = ["B", "KB", "MB", "GB"]; let i = 0;
        while (b >= 1024 && i < 3) { b /= 1024; i++; }
        return (i ? b.toFixed(1).replace(".", ",") : b) + " " + u[i];
    }
    function haceCuanto(ms) {
        if (!ms) return "Sin registro";
        const hoy = new Date(); hoy.setHours(0, 0, 0, 0);
        const dias = Math.floor((hoy - new Date(ms).setHours(0, 0, 0, 0)) / 86400000);
        return dias <= 0 ? "Hoy" : dias === 1 ? "Ayer" : dias < 30 ? "Hace " + dias + " días" : new Date(ms).toLocaleDateString(Qt.locale("es_MX"), "d MMM yyyy");
    }
    // Categoria del .desktop, la principal primero, en español.
    readonly property var nombresCategoria: ({ Game: "Juegos", AudioVideo: "Multimedia", Audio: "Audio", Video: "Vídeo", Development: "Programación",
        Education: "Educación", Graphics: "Gráficos", Network: "Internet", Office: "Oficina", Science: "Ciencia", Settings: "Configuración",
        System: "Sistema", Utility: "Utilidades", WebBrowser: "Navegador", Chat: "Mensajes", Music: "Música", FileManager: "Archivos" })
    function categoria(e) {
        const c = e.categories || [];
        for (const k of ["Game", "WebBrowser", "Chat", "Music", "FileManager", "Development", "Graphics", "Office", "AudioVideo", "Audio", "Video", "Network", "Education", "Science", "Settings", "System", "Utility"])
            if (c.includes(k)) return nombresCategoria[k];
        return c[0] || "Sin categoría";
    }

    Column {
        id: col
        x: 24; y: 22; width: parent.width - 48
        spacing: 16

        // ---- Cabecera: icono grande, nombre y descripcion ----
        Row {
            visible: v.tipo !== "calc" && v.tipo !== "emoji"
            width: parent.width; spacing: 16
            Item {
                width: 72; height: 72
                Image {
                    anchors.fill: parent; visible: !!v.app
                    sourceSize: Qt.size(144, 144)
                    source: v.app ? Quickshell.iconPath(v.app.icon, "application-x-executable") : ""
                }
                Image {   // miniatura de una imagen
                    anchors.fill: parent; visible: v.esImagen
                    fillMode: Image.PreserveAspectCrop; asynchronous: true
                    sourceSize: Qt.size(144, 144)
                    source: v.esImagen ? "file://" + v.ruta : ""
                }
                Rectangle {
                    anchors.fill: parent; visible: !v.app && !v.esImagen
                    radius: 20
                    color: v.accion || v.tipo === "timer" || v.tipo === "timerFin" ? Qt.alpha(v.tono, 0.18) : Estilo.tarjeta
                    Simbolo {
                        anchors.centerIn: parent; font.pixelSize: 36
                        color: v.accion ? (v.accion.rojo ? Estilo.peligro : v.tono) : v.tono
                        text: v.accion ? v.accion.icono : ({ archivo: "description", web: "travel_explore", timer: "timer", timerFin: "timer_off" })[v.tipo] || ""
                    }
                }
            }
            Column {
                width: parent.width - 88; anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Texto { width: parent.width; elide: Text.ElideRight; text: v.datos ? v.datos.titulo : ""; font { pixelSize: 22; weight: Font.DemiBold; letterSpacing: -0.3 } }
                Texto {
                    width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                    visible: text !== ""
                    text: v.app ? (v.app.comment || v.app.genericName || "") : v.tipo === "archivo" ? v.datos.sub
                        : v.accion && v.accion.peligro ? "Pulse Enter dos veces para confirmar" : v.datos ? v.datos.sub || "" : ""
                    color: Estilo.texto2; font.pixelSize: 13
                    font.family: v.tipo === "archivo" ? Estilo.fuenteMono : Estilo.letra
                }
            }
        }

        // ---- Calculadora: el resultado grande ----
        Column {
            visible: v.tipo === "calc"
            width: parent.width; spacing: 4
            Text { text: v.tipo === "calc" ? v.datos.sub : ""; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 15 } }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: v.tipo === "calc" ? v.datos.titulo : ""; color: Estilo.texto
                font { family: Estilo.fuenteMono; pixelSize: 46; weight: Font.Medium }
                font.features: { "tnum": 1 }
            }
            Texto { text: "Enter copia el resultado"; color: Estilo.texto3; font.pixelSize: 12; topPadding: 6 }
        }

        // ---- Emoji: grande y todas sus palabras ----
        Column {
            visible: v.tipo === "emoji"
            width: parent.width; spacing: 10
            Text { text: v.tipo === "emoji" ? v.datos.titulo : ""; font.pixelSize: 72 }
            Texto { width: parent.width; wrapMode: Text.WordWrap; text: v.tipo === "emoji" ? (v.datos.palabras || v.datos.sub).split(" ").join(" · ") : ""; color: Estilo.texto2; font.pixelSize: 13 }
            Texto { text: "Enter lo copia"; color: Estilo.texto3; font.pixelSize: 12 }
        }

        // ---- App: datos de uso y categoria ----
        Row {
            visible: !!v.app
            width: parent.width; spacing: 8
            readonly property real ancho: (width - 2 * spacing) / 3
            Dato { width: parent.ancho; titulo: "Abierta"; valor: v.app ? (v.lz.usos[v.app.id] || 0) + ((v.lz.usos[v.app.id] || 0) === 1 ? " vez" : " veces") : "" }
            Dato { width: parent.ancho; titulo: "Última vez"; valor: v.app ? v.haceCuanto(v.lz.ultimas[v.app.id]) : "" }
            Dato { width: parent.ancho; titulo: "Categoría"; valor: v.app ? v.categoria(v.app) : "" }
        }

        // ---- Archivo: tipo, tamano, fecha ----
        Row {
            visible: v.tipo === "archivo"
            width: parent.width; spacing: 8
            readonly property real ancho: (width - 2 * spacing) / 3
            Dato { width: parent.ancho; titulo: "Tipo"; valor: v.infoArchivo ? v.infoArchivo.mime.split("/").pop() : "…" }
            Dato { width: parent.ancho; titulo: "Tamaño"; valor: v.infoArchivo ? v.tamano(v.infoArchivo.bytes) : "…" }
            Dato { width: parent.ancho; titulo: "Modificado"; valor: v.infoArchivo ? v.haceCuanto(v.infoArchivo.fecha.getTime()) : "…" }
        }

        // ---- Tema: sus dos colores ----
        Row {
            visible: v.esTema
            spacing: 10
            Repeater {
                model: v.esTema && Estilo.temas[v.datos.tema] ? [["Acento", Estilo.temas[v.datos.tema].acento], ["Acento 2", Estilo.temas[v.datos.tema].acento2 || Qt.darker(Estilo.temas[v.datos.tema].acento, 1.6)]] : []
                Column {
                    required property var modelData
                    spacing: 6
                    Rectangle { width: 96; height: 56; radius: 14; color: modelData[1]; border.width: 1; border.color: Estilo.borde }
                    Texto { text: modelData[0]; color: Estilo.texto2; font.pixelSize: 12 }
                    Text { text: String(modelData[1]).toUpperCase(); color: Estilo.texto3; font { family: Estilo.fuenteMono; pixelSize: 11 } }
                }
            }
        }

        // ---- Accion con interruptor: estado ----
        Rectangle {
            visible: !!v.accion && !!v.accion.interruptor
            width: parent.width; height: 52; radius: 14
            color: Estilo.tarjeta; border.width: 1; border.color: Estilo.borde
            readonly property bool encendido: !!v.accion && !!v.accion.interruptor && v.accion.encendido()
            Texto { x: 16; anchors.verticalCenter: parent.verticalCenter; text: parent.encendido ? "Encendido" : "Apagado"; font { pixelSize: 14; weight: Font.DemiBold } }
            Interruptor { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } encendido: parent.encendido; tono: v.tono; onCambiar: v.accion.fn() }
        }

        // ---- Acciones ----
        Column {
            visible: lista.count > 0
            width: parent.width; spacing: 2
            Texto { text: v.app ? "ACCIONES DE LA APP" : "ACCIONES"; color: Estilo.texto3; font { pixelSize: 11; weight: Font.DemiBold; letterSpacing: 0.8 } bottomPadding: 6 }
            Repeater {
                id: lista
                // [icono, texto, tecla, funcion]
                model: {
                    if (v.app) return [["play_arrow", "Abrir", "Enter", () => v.lz.abrirApp(v.app)]]
                        .concat((v.app.actions || []).slice(0, 9).map((a, i) => ["bolt", a.name, "Ctrl " + (i + 1), () => v.lz.abrirApp(v.app, a)]));
                    if (v.tipo === "archivo") return [
                        ["open_in_new", "Abrir", "Enter", () => v.lz.activar(v.datos)],
                        ["folder_open", "Abrir carpeta", "", () => { v.lz.ejecutar(["xdg-open", v.ruta.slice(0, v.ruta.lastIndexOf("/"))]); v.lz.cerrar(); }],
                        ["content_copy", "Copiar ruta", "", () => { v.lz.ejecutar(["wl-copy", v.ruta]); v.lz.cerrar(); }]];
                    return [];
                }
                delegate: Rectangle {
                    id: fa
                    required property var modelData
                    required property int index
                    width: parent.width; height: 40; radius: 11
                    color: zFa.containsMouse ? Estilo.realce : index === 0 ? Estilo.tarjeta : Estilo.nada
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                    Simbolo { x: 14; anchors.verticalCenter: parent.verticalCenter; text: fa.modelData[0]; font.pixelSize: 18; color: fa.index === 0 ? "#30d158" : Estilo.texto2 }
                    Texto { x: 44; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 140; elide: Text.ElideRight; text: fa.modelData[1]; font.pixelSize: 14 }
                    Rectangle {
                        visible: fa.modelData[2] !== ""
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        width: tTecla.implicitWidth + 12; height: 20; radius: 6
                        color: Estilo.hundido; border.width: 1; border.color: Estilo.borde
                        Text { id: tTecla; anchors.centerIn: parent; text: fa.modelData[2]; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 10 } }
                    }
                    MouseArea { id: zFa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fa.modelData[3]() }
                }
            }
        }
        Texto { visible: !!v.app && !(v.app.actions || []).length; text: "Esta app no trae más acciones."; color: Estilo.texto3; font.pixelSize: 12 }
    }

    component Dato: Rectangle {
        id: dt
        property string titulo
        property string valor
        height: 62; radius: 14
        color: Estilo.tarjeta; border.width: 1; border.color: Estilo.borde
        Column {
            x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28; spacing: 3
            Texto { text: dt.titulo; color: Estilo.texto2; font.pixelSize: 11 }
            Texto { width: parent.width; elide: Text.ElideRight; text: dt.valor; font { pixelSize: 15; weight: Font.DemiBold } }
        }
    }
    component Interruptor: Rectangle {
        id: it
        property bool encendido
        property color tono
        signal cambiar()
        width: 40; height: 24; radius: 12
        color: encendido ? tono : Estilo.apagado
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
        Rectangle {
            y: 2; width: 20; height: 20; radius: 10
            color: it.encendido ? "#ffffff" : Estilo.texto2
            x: it.encendido ? 18 : 2
            Behavior on x { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.6) } }
        }
        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: it.cambiar() }
    }
    component Texto: Text {
        color: Estilo.texto
        font { family: Estilo.letra; pixelSize: 13; letterSpacing: -0.08 }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 18 }
        font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 20 }
        renderType: Text.NativeRendering
    }
}
