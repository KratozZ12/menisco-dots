import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Notas Material You vivas (solo M; maqueta aprobada): sobre primaryContainer, "Pendientes" con el
// numero dentro de un estallido (tertiary). Pendiente = galleta de 4 en contorno; hecha = se
// transforma en flor rellena (tertiary) y el texto se tacha. Clic en la forma la marca; clic en el
// texto lo edita; Enter guarda y abre otra.
Item {
    id: no
    property var mat: Material.base
    property string tamano: "M"
    property bool editable: true
    signal quiereTeclado(bool si)
    readonly property var l: Datos.notas
    readonly property var k: no.mat.r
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
mat: no.mat

        anchors.fill: parent
        fondo: no.k.primaryContainer
        Text { x: Material.margen + 2; y: Material.margen - 2; text: "Pendientes"; color: no.k.onPrimaryContainer; font { family: Material.letra; pixelSize: 22 } font.variableAxes: { "wght": 800, "wdth": 110 } }
        Forma {
            anchors { right: parent.right; rightMargin: Material.margen; top: parent.top; topMargin: Material.margen - 6 }
            width: 44; height: 44
            forma: "estallido"; color: no.k.tertiary
            Text { anchors.centerIn: parent; text: no.l.filter(x => !x.hecha).length; color: no.k.onTertiary; font { family: Material.letra; pixelSize: 17; weight: Font.ExtraBold } }
        }
        Flickable {
            x: Material.margen; y: Material.margen + 38; width: parent.width - 2 * Material.margen; height: parent.height - y - 10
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
                        width: filas.width; height: 36
                        property real t: nota.hecha ? 1 : 0
                        Behavior on t { NumberAnimation { duration: Estilo.t(450); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                        Forma {
                            id: casilla
                            visible: !fila.nueva
                            x: 2; anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24
                            forma: "galleta4"; otra: "flor"; t: fila.t; giro: fila.t * 45
                            color: fila.nota.hecha ? no.k.tertiary : no.k.onPrimaryContainer
                            borde: fila.nota.hecha ? 0 : 2
                            MouseArea { anchors { fill: parent; margins: -6 } enabled: no.editable; cursorShape: Qt.PointingHandCursor; onClicked: no.poner(fila.index, { hecha: !fila.nota.hecha }) }
                        }
                        Text {
                            visible: no.editando !== fila.index
                            x: fila.nueva ? 2 : 36; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x
                            elide: Text.ElideRight
                            text: fila.nueva ? "+ Añadir" : fila.nota.texto
                            color: no.k.onPrimaryContainer
                            opacity: fila.nueva || fila.nota.hecha ? 0.6 : 1
                            font { family: Material.letra; pixelSize: 17; weight: Font.Medium; strikeout: !fila.nueva && fila.nota.hecha }
                            MouseArea { anchors.fill: parent; enabled: no.editable; cursorShape: Qt.IBeamCursor; onClicked: no.editando = fila.index }
                        }
                        TextInput {
                            visible: no.editando === fila.index
                            x: 36; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x; clip: true
                            color: no.k.onPrimaryContainer; selectionColor: Qt.alpha(no.k.tertiary, 0.5)
                            font { family: Material.letra; pixelSize: 17 }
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
