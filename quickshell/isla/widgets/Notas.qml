import QtQuick
import qs
import qs.widgets.estilos

// Notas (estilo Menisco, solo M): una lista corta. El circulo marca la nota como hecha (tachada);
// clic en el texto lo edita; Enter guarda y abre una nota nueva; vacia y Enter, se borra.
// Se guarda solo (Datos.notas, notas.json). Fuera del modo edicion recibe clics y teclado.
Item {
    id: no
    property string tamano: "M"
    property bool editable: true
    readonly property var l: Datos.notas
    readonly property real m: Menisco.margen
    property int editando: -1                 // indice que se esta escribiendo (-1 ninguno)
    signal quiereTeclado(bool si)
    onEditandoChanged: quiereTeclado(editando >= 0)

    function poner(i, campos) {
        const n = l.slice();
        if (i >= n.length) n.push(Object.assign({ texto: "", hecha: false }, campos));
        else n[i] = Object.assign({}, n[i], campos);
        Datos.guardarNotas(n);
    }
    function borrar(i) { Datos.guardarNotas(l.filter((x, j) => j !== i)); }

    Rotulo { x: no.m; y: no.m - 2; text: "Notas" }
    Text { anchors { right: parent.right; rightMargin: no.m } y: no.m - 2; text: no.l.filter(x => !x.hecha).length; color: Menisco.texto3; font { family: Estilo.fuenteMono; pixelSize: 11 } }
    Flickable {
        x: no.m; y: no.m + 22; width: parent.width - 2 * no.m; height: parent.height - y - 10
        contentHeight: filas.height
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: filas
            width: parent.width
            Repeater {
                model: no.l.length + 1          // la ultima fila es para escribir una nueva
                delegate: Item {
                    id: fila
                    required property int index
                    readonly property bool nueva: index >= no.l.length
                    readonly property var nota: nueva ? { texto: "", hecha: false } : no.l[index]
                    width: filas.width; height: 36
                    Rectangle { visible: fila.index > 0; width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.08) }
                    Rectangle {
                        id: circulo
                        visible: !fila.nueva
                        x: 2; anchors.verticalCenter: parent.verticalCenter
                        width: 14; height: 14; radius: 7
                        color: fila.nota.hecha ? Menisco.texto : "transparent"
                        border.width: 1.5; border.color: fila.nota.hecha ? Menisco.texto : Menisco.texto3
                        MouseArea { anchors { fill: parent; margins: -8 } enabled: no.editable; cursorShape: Qt.PointingHandCursor; onClicked: no.poner(fila.index, { hecha: !fila.nota.hecha }) }
                    }
                    Text {
                        visible: no.editando !== fila.index
                        x: 26; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x
                        elide: Text.ElideRight
                        text: fila.nueva ? "Añadir nota" : fila.nota.texto
                        color: fila.nueva ? Menisco.texto3 : fila.nota.hecha ? Menisco.texto3 : Menisco.texto
                        font { family: Estilo.fuenteSans; pixelSize: 14; strikeout: !fila.nueva && fila.nota.hecha }
                        MouseArea { anchors.fill: parent; enabled: no.editable; cursorShape: Qt.IBeamCursor; onClicked: no.editando = fila.index }
                    }
                    TextInput {
                        id: campo
                        visible: no.editando === fila.index
                        x: 26; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x
                        color: Menisco.texto; selectionColor: Qt.alpha(Menisco.acento, 0.4)
                        font { family: Estilo.fuenteSans; pixelSize: 14 }
                        clip: true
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
                        Keys.onEscapePressed: { no.editando = -1; }
                    }
                }
            }
        }
    }
}
