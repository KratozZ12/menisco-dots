import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Notas Material You (solo M): "Pendientes" y la lista con casillas de M3 (borde de 2 dp; marcada:
// rellena en primary con la palomita en onPrimary). Cada fila en su contenedor redondeado.
// Clic en la casilla la marca; clic en el texto lo edita; Enter guarda y abre otra.
Item {
    id: no
    property string tamano: "M"
    property bool editable: true
    signal quiereTeclado(bool si)
    readonly property var l: Datos.notas
    readonly property var k: Material.r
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
        Text { x: Material.margen + 2; y: Material.margen - 2; text: "Pendientes"; color: no.k.onSurface; font { family: Material.letra; pixelSize: 20; weight: Font.DemiBold } }
        Flickable {
            x: Material.margen; y: Material.margen + 32; width: parent.width - 2 * Material.margen; height: parent.height - y - 12
            contentHeight: filas.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: filas
                width: parent.width; spacing: 3
                Repeater {
                    model: no.l.length + 1
                    delegate: Rectangle {
                        id: fila
                        required property int index
                        readonly property bool nueva: index >= no.l.length
                        readonly property var nota: nueva ? { texto: "", hecha: false } : no.l[index]
                        width: filas.width; height: 40; radius: 14
                        color: nueva ? "transparent" : no.k.surfaceContainerHigh
                        Rectangle {
                            id: casilla
                            visible: !fila.nueva
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 18; height: 18; radius: 3
                            color: fila.nota.hecha ? no.k.primary : "transparent"
                            border.width: fila.nota.hecha ? 0 : 2; border.color: no.k.onSurfaceVariant
                            Text {
                                anchors.centerIn: parent; visible: fila.nota.hecha
                                text: "check"; color: no.k.onPrimary
                                font { family: "Material Symbols Rounded"; pixelSize: 16 }
                                font.variableAxes: { "FILL": 0, "wght": 700, "opsz": 20 }
                                renderType: Text.NativeRendering
                            }
                            MouseArea { anchors { fill: parent; margins: -8 } enabled: no.editable; cursorShape: Qt.PointingHandCursor; onClicked: no.poner(fila.index, { hecha: !fila.nota.hecha }) }
                        }
                        Text {
                            visible: no.editando !== fila.index
                            x: fila.nueva ? 12 : 44; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 10
                            elide: Text.ElideRight
                            text: fila.nueva ? "+ Añadir" : fila.nota.texto
                            color: fila.nueva || fila.nota.hecha ? no.k.onSurfaceVariant : no.k.onSurface
                            font { family: Material.letra; pixelSize: 16; strikeout: !fila.nueva && fila.nota.hecha }
                            MouseArea { anchors.fill: parent; enabled: no.editable; cursorShape: Qt.IBeamCursor; onClicked: no.editando = fila.index }
                        }
                        TextInput {
                            visible: no.editando === fila.index
                            x: 44; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 10; clip: true
                            color: no.k.onSurface; selectionColor: Qt.alpha(no.k.primary, 0.4)
                            font { family: Material.letra; pixelSize: 16 }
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
}
