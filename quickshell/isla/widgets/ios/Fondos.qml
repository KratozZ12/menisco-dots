import QtQuick
import QtQuick.Effects

// Los dos fondos del vidrio iOS, compartidos por todas las piezas de una pantalla: el wallpaper a
// todo color con poco desenfoque (blurRadius 6 de la referencia, para casi todos) y con mucho (30,
// el de Musica). Visibles y ocultos con hideSource, como el del Velo (ver CapaWidgets.qml); sin
// tamaño no se dibujan (con 0 px Qt se atasca en el hilo de dibujo).
Item {
    id: f
    required property Item fuente      // el wallpaper nitido, del tamaño del lienzo
    readonly property alias suave: texSuave
    readonly property alias fuerte: texFuerte
    readonly property bool conTamano: width >= 1 && height >= 1
    MultiEffect { id: suave; anchors.fill: parent; visible: f.conTamano; source: f.fuente; blurEnabled: true; blur: 1; blurMax: 16; autoPaddingEnabled: false }
    MultiEffect { id: fuerte; anchors.fill: parent; visible: f.conTamano; source: f.fuente; blurEnabled: true; blur: 1; blurMax: 48; autoPaddingEnabled: false }
    ShaderEffectSource { id: texSuave; sourceItem: f.conTamano ? suave : null; hideSource: true; width: 1; height: 1; opacity: 0.01 }
    ShaderEffectSource { id: texFuerte; sourceItem: f.conTamano ? fuerte : null; hideSource: true; width: 1; height: 1; opacity: 0.01 }
}
