import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Notas iOS (maqueta aprobada, como el widget de Recordatorios de Apple): "Notas" en seminegrita
// con el numero de pendientes grande a la derecha (amarillo en solido) y la lista con circulos.
// El circulo marca hecha (tachada, atenuada); clic en el texto lo edita; Enter guarda y abre otra.
// Mismos datos que el estilo Menisco (Datos.notas).
Item {
    id: no
    property string tamano: "M"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    property bool editable: true
    signal quiereTeclado(bool si)
    readonly property var l: Datos.notas
    readonly property bool solido: material === "solido"
    readonly property color marca: solido ? Ios.amarillo : Ios.texto
    property int editando: -1
    onEditandoChanged: quiereTeclado(editando >= 0)
    function poner(i, campos) {
        const n = l.slice();
        if (i >= n.length) n.push(Object.assign({ texto: "", hecha: false }, campos));
        else n[i] = Object.assign({}, n[i], campos);
        Datos.guardarNotas(n);
    }
    function borrar(i) { Datos.guardarNotas(l.filter((x, j) => j !== i)); }

    Tarjeta {
        anchors.fill: parent
        material: no.material; fondo: no.fondo; gx: no.gx; gy: no.gy
        Item {
            x: Ios.margen; y: Ios.margen - 2; width: parent.width - 2 * Ios.margen; height: 32
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Notas"; color: no.marca; font { family: Ios.letra; pixelSize: 19; weight: Font.DemiBold } }
            Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: no.l.filter(x => !x.hecha).length; color: no.marca; font { family: Ios.letra; pixelSize: 31; weight: Font.DemiBold } }
        }
        Flickable {
            x: Ios.margen; y: Ios.margen + 34; width: parent.width - 2 * Ios.margen; height: parent.height - y - 10
            contentHeight: filas.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: filas
                width: parent.width
                Repeater {
                    model: no.l.length + 1
                    delegate: Item {
                        id: fila
                        required property int index
                        readonly property bool nueva: index >= no.l.length
                        readonly property var nota: nueva ? { texto: "", hecha: false } : no.l[index]
                        width: filas.width; height: 34
                        Simbolo {
                            id: circulo
                            anchors.verticalCenter: parent.verticalCenter
                            text: fila.nueva ? "add_circle" : fila.nota.hecha ? "check_circle" : "radio_button_unchecked"
                            color: fila.nota.hecha ? no.marca : (no.solido ? Ios.gris : Qt.rgba(1, 1, 1, 0.6))
                            font.variableAxes: { "FILL": fila.nota.hecha ? 1 : 0, "wght": 400, "opsz": 24 }
                            MouseArea { anchors { fill: parent; margins: -6 } enabled: no.editable && !fila.nueva; cursorShape: Qt.PointingHandCursor; onClicked: no.poner(fila.index, { hecha: !fila.nota.hecha }) }
                        }
                        Text {
                            visible: no.editando !== fila.index
                            x: 32; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x
                            elide: Text.ElideRight
                            text: fila.nueva ? "Añadir" : fila.nota.texto
                            color: fila.nueva || fila.nota.hecha ? (no.solido ? Ios.gris : Ios.texto3) : Ios.texto
                            font { family: Ios.letra; pixelSize: 16; weight: Font.Medium; strikeout: !fila.nueva && fila.nota.hecha }
                            MouseArea { anchors.fill: parent; enabled: no.editable; cursorShape: Qt.IBeamCursor; onClicked: no.editando = fila.index }
                        }
                        TextInput {
                            visible: no.editando === fila.index
                            x: 32; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x; clip: true
                            color: Ios.texto; selectionColor: Qt.alpha(no.marca, 0.4)
                            font { family: Ios.letra; pixelSize: 16; weight: Font.Medium }
                            onVisibleChanged: if (visible) { text = fila.nota.texto; forceActiveFocus(); }
                            onActiveFocusChanged: if (!activeFocus && no.editando === fila.index) guardar(false)
                            function guardar(seguir) {
                                const t = text.trim(), i = fila.index;
                                no.editando = -1;
                                if (!t) { if (!fila.nueva) no.borrar(i); return; }
                                no.poner(i, { texto: t });
                                if (seguir) Qt.callLater(() => { no.editando = no.l.length; });
                            }
                            Keys.onReturnPressed: guardar(true)
                            Keys.onEnterPressed: guardar(true)
                            Keys.onEscapePressed: no.editando = -1
                        }
                    }
                }
            }
        }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 22 }
        renderType: Text.NativeRendering
    }
}
