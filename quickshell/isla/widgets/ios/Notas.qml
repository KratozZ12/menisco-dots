import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Notas iOS (solo M): cabecera "Notas · Hoy" (amarilla de sistema en solido, blanca en vidrio) y
// la lista de pendientes. Clic en una nota la marca hecha (tachada) o la desmarca; doble clic la
// edita; "Añadir" escribe una nueva. Mismos datos que el estilo Menisco (Datos.notas).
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
        Rectangle {
            width: parent.width; height: 42
            color: no.material === "solido" ? Ios.amarillo : Qt.rgba(1, 1, 1, 0.92)
            Text { x: Ios.margen; anchors.verticalCenter: parent.verticalCenter; text: "Notas"; color: "#000000"; font { family: Ios.letra; pixelSize: 15; weight: Font.Bold } }
            Text { anchors { right: parent.right; rightMargin: Ios.margen; verticalCenter: parent.verticalCenter } text: "Hoy"; color: Qt.rgba(0, 0, 0, 0.55); font { family: Ios.letra; pixelSize: 13; weight: Font.DemiBold } }
        }
        Text { x: Ios.margen; y: 56; text: "Pendientes"; color: Ios.texto; font { family: Ios.letra; pixelSize: 16; weight: Font.Bold } }
        Flickable {
            x: Ios.margen; y: 82; width: parent.width - 2 * Ios.margen; height: parent.height - y - 12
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
                        width: filas.width; height: 22
                        Text {
                            visible: no.editando !== fila.index
                            width: parent.width; elide: Text.ElideRight
                            text: fila.nueva ? "+ Añadir" : fila.nota.texto
                            color: fila.nueva || fila.nota.hecha ? Ios.texto3 : Ios.texto2
                            font { family: Ios.letra; pixelSize: 14; strikeout: !fila.nueva && fila.nota.hecha }
                            MouseArea {
                                anchors.fill: parent; enabled: no.editable; cursorShape: Qt.PointingHandCursor
                                onClicked: { if (fila.nueva) no.editando = fila.index; else no.poner(fila.index, { hecha: !fila.nota.hecha }); }
                                onDoubleClicked: no.editando = fila.index
                            }
                        }
                        TextInput {
                            visible: no.editando === fila.index
                            width: parent.width; clip: true
                            color: Ios.texto; selectionColor: Qt.alpha(Ios.amarillo, 0.4)
                            font { family: Ios.letra; pixelSize: 14 }
                            onVisibleChanged: if (visible) { text = fila.nota.texto; forceActiveFocus(); }
                            onActiveFocusChanged: if (!activeFocus && no.editando === fila.index) guardar()
                            function guardar() {
                                const t = text.trim(), i = fila.index;
                                no.editando = -1;
                                if (!t) { if (!fila.nueva) no.borrar(i); return; }
                                no.poner(i, { texto: t });
                            }
                            Keys.onReturnPressed: guardar()
                            Keys.onEnterPressed: guardar()
                            Keys.onEscapePressed: no.editando = -1
                        }
                    }
                }
            }
        }
    }
}
