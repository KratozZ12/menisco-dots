import QtQuick

// TextoVivo: texto que se mueve al cambiar (la idea de torph, github.com/lochie/torph, MIT).
// - Si solo cambian cifras y la forma es la misma (14:59 -> 15:00, 60 -> 61), cada cifra que cambia
//   gira: la vieja sube y se va, la nueva entra desde abajo.
// - Si cambia el texto, las letras del principio que se repiten se quedan quietas; el resto se va
//   hacia arriba desvaneciendose y lo nuevo entra desde abajo, letra por letra.
// Cada letra es su propio Text; el ancho se anima. En modo juego (Estilo.t = 0) todo es instantaneo.
// Si no cabe en `limite` (cuando se pone), se dibuja como texto normal con elipsis, sin animar.
Item {
    id: tv
    property string text
    property color color: Estilo.texto
    property alias font: medida.font
    property alias elide: medida.elide
    property real limite: -1
    property int horizontalAlignment: Text.AlignLeft     // con ancho fijo: donde va el texto dentro
    readonly property real anchoTexto: metricas.advanceWidth(text)
    readonly property bool cabe: limite < 0 || anchoTexto <= limite + 0.5

    property real anchoAnimado: anchoTexto
    Behavior on anchoAnimado { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
    implicitWidth: cabe ? anchoAnimado : limite
    implicitHeight: metricas.height
    baselineOffset: metricas.ascent      // para poder alinear "%" y unidades por la linea base

    Text {
        id: medida
        visible: !tv.cabe
        width: tv.limite
        text: tv.text
        color: tv.color
        font { family: Estilo.fuenteSans; pixelSize: 13; hintingPreference: Font.PreferNoHinting }
        elide: Text.ElideRight
        onFontChanged: tv.rehacer()
    }
    FontMetrics { id: metricas; font: medida.font }

    Item {
        id: capa
        visible: tv.cabe; clip: true
        width: tv.anchoAnimado + 2; height: parent.height      // +2: la ultima letra no se recorta
        x: tv.horizontalAlignment === Text.AlignRight ? tv.width - width : tv.horizontalAlignment === Text.AlignHCenter ? (tv.width - width) / 2 : 0
    }

    Component {
        id: cPieza
        Text {
            id: pz
            property real dy: 0
            y: dy
            font: medida.font
            color: tv.color
            function entrar(desde, retraso) { opacity = 0; dy = desde; pausaE.duration = Estilo.t(retraso); animEntrar.start(); }
            function salir(hacia, retraso) { animEntrar.stop(); hastaY.to = hacia; pausaS.duration = Estilo.t(retraso); animSalir.start(); }
            SequentialAnimation {
                id: animEntrar
                PauseAnimation { id: pausaE; duration: 0 }
                ParallelAnimation {
                    NumberAnimation { target: pz; property: "opacity"; to: 1; duration: Estilo.t(260); easing.type: Easing.OutCubic }
                    NumberAnimation { target: pz; property: "dy"; to: 0; duration: Estilo.t(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos }
                }
            }
            SequentialAnimation {
                id: animSalir
                PauseAnimation { id: pausaS; duration: 0 }
                ParallelAnimation {
                    NumberAnimation { target: pz; property: "opacity"; to: 0; duration: Estilo.t(200); easing.type: Easing.OutCubic }
                    NumberAnimation { id: hastaY; target: pz; property: "dy"; duration: Estilo.t(300); easing.type: Easing.InCubic }
                }
                ScriptAction { script: pz.destroy() }
            }
        }
    }

    property var piezas: []
    property string previo: ""
    property bool listo: false
    function forma(s) { return s.replace(/\d/g, "0"); }
    function crear(letras, i) { return cPieza.createObject(capa, { text: letras[i], x: metricas.advanceWidth(letras.slice(0, i).join("")) }); }
    function rehacer() {
        if (!listo) return;
        for (const p of piezas) p.destroy();
        const b = Array.from(text);
        piezas = b.map((c, i) => crear(b, i));
        previo = text;
    }
    function actualizar() {
        if (!listo || text === previo) return;
        const a = Array.from(previo), b = Array.from(text), h = metricas.height, nuevas = piezas.slice();
        previo = text;
        if (a.length === b.length && forma(a.join("")) === forma(b.join(""))) {
            // Misma forma: giran solo las cifras que cambiaron.
            for (let i = 0; i < b.length; i++) if (a[i] !== b[i]) {
                nuevas[i].salir(-h * 0.85, 0);
                nuevas[i] = crear(b, i); nuevas[i].entrar(h * 0.85, 0);
            }
        } else {
            let p = 0;
            while (p < a.length && p < b.length && a[p] === b[p]) p++;
            for (let k = p; k < nuevas.length; k++) nuevas[k].salir(-6, (k - p) * 18);
            nuevas.length = p;
            for (let k = p; k < b.length; k++) { const n = crear(b, k); n.entrar(7, 110 + (k - p) * 22); nuevas.push(n); }
        }
        piezas = nuevas;
    }
    onTextChanged: actualizar()
    Component.onCompleted: { listo = true; rehacer(); }
}
