import QtQuick
import qs

// Los colores Material You de UN widget: la paleta de su semilla (fondo, azul o rosa), que calcula
// Material.qml. Cada widget Material tiene el suyo (Pieza.qml); "pide" avisa de que se usa.
QtObject {
    property string semilla: "fondo"
    property bool pide: false
    readonly property var r: Material.paletas[semilla] || Material.r0
    onPideChanged: if (pide) Material.pedir(semilla)
    onSemillaChanged: if (pide) Material.pedir(semilla)
    Component.onCompleted: if (pide) Material.pedir(semilla)
}
