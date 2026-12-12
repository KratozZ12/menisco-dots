import QtQuick
import QtQuick.Effects

// RollingDigit de la referencia: al cambiar la cifra, la vieja sube encogiendose y desenfocandose
// y la nueva entra desde abajo con un rebote de resorte.
Item {
    id: ro
    property string value: "0"
    property color tinta: "#ffffff"
    property string familia: ""
    property real tam: 96
    property real alfa: 1
    property int duracion: 520
    readonly property real alturaLetra: fm.ascent + fm.descent
    readonly property real p: Math.max(0, Math.min(1, avance))
    readonly property real velocidad: Math.sin(Math.PI * p)
    readonly property real resorte: -Math.exp(-5.2 * tResorte) * Math.cos(7.6 * tResorte) * alturaLetra * 0.12
    property string reposo: value
    property string desde: value
    property string hasta: value
    property bool cambiando: false
    property real avance: 1
    property real tResorte: 0
    property real escEntra: 1
    property real escSale: 1
    function acotar(v, a, b) { return Math.max(a, Math.min(b, v)); }
    FontMetrics { id: fm; font { family: ro.familia; pixelSize: ro.tam; weight: Font.Thin } }
    onValueChanged: {
        if (value === reposo && !cambiando) return;
        desde = cambiando ? hasta : reposo; hasta = value;
        avance = 0; tResorte = 0; cambiando = true;
        rueda.restart();
    }
    Text {
        anchors.centerIn: parent
        visible: !ro.cambiando
        text: ro.reposo; color: ro.tinta; opacity: ro.alfa
        font { family: ro.familia; pixelSize: ro.tam; weight: Font.Thin }
    }
    Text {
        id: sale
        width: ro.width; height: ro.alturaLetra
        y: (ro.height - height) / 2 + ro.resorte
        visible: ro.cambiando
        text: ro.desde; color: ro.tinta
        opacity: ro.alfa * (1 - ro.acotar((ro.p - 0.55) / 0.40, 0, 1))
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        font { family: ro.familia; pixelSize: ro.tam; weight: Font.Thin }
        transform: Scale { origin.x: sale.width / 2; origin.y: sale.height; xScale: ro.escSale; yScale: ro.escSale }
        layer.enabled: ro.cambiando
        layer.smooth: true
        layer.effect: MultiEffect { blurEnabled: true; blurMax: 12; blur: ro.acotar(Math.pow(ro.p, 0.45) * 0.64 + ro.velocidad * 0.40, 0, 1) }
    }
    Text {
        id: entra
        width: ro.width; height: ro.alturaLetra
        y: (ro.height - height) / 2 + ro.resorte
        visible: ro.cambiando
        text: ro.hasta; color: ro.tinta
        opacity: ro.alfa * ro.acotar(ro.p / 0.30, 0, 1)
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        font { family: ro.familia; pixelSize: ro.tam; weight: Font.Thin }
        transform: Scale { origin.x: entra.width / 2; origin.y: 0; xScale: ro.escEntra; yScale: ro.escEntra }
        layer.enabled: ro.cambiando
        layer.smooth: true
        layer.effect: MultiEffect { blurEnabled: true; blurMax: 12; blur: ro.acotar(Math.pow(1 - ro.p, 0.45) * 0.78 + ro.velocidad * 0.34, 0, 1) }
    }
    SequentialAnimation {
        id: rueda
        ParallelAnimation {
            NumberAnimation { target: ro; property: "avance"; from: 0; to: 1; duration: ro.duracion; easing.type: Easing.OutCubic }
            NumberAnimation { target: ro; property: "tResorte"; from: 0; to: 1; duration: Math.round(ro.duracion * 1.25) }
            NumberAnimation { target: ro; property: "escEntra"; from: 0; to: 1; duration: ro.duracion; easing.type: Easing.OutQuint }
            NumberAnimation { target: ro; property: "escSale"; from: 1; to: 0; duration: ro.duracion; easing.type: Easing.OutQuint }
        }
        onFinished: { ro.reposo = ro.hasta; ro.avance = 1; ro.tResorte = 0; ro.escEntra = 1; ro.escSale = 1; ro.cambiando = false; }
    }
}
