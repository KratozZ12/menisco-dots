import QtQuick

// Aguja de pastilla de los relojes de jaxparrow07/liquidglass-kde-widgets: un tallo fino de 0.15 r
// desde el centro y luego la pastilla ancha. Gira sobre el centro de su padre.
Item {
    id: ag
    property real rad: 50
    property color color: "#ffffff"
    property real largo: 50
    property real angulo: 0
    width: rad * 0.065; height: largo
    x: parent.width / 2 - width / 2; y: parent.height / 2 - largo
    transform: Rotation { origin.x: ag.width / 2; origin.y: ag.largo; angle: ag.angulo }
    Rectangle { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } width: ag.rad * 0.0336; height: ag.rad * 0.15; color: ag.color; antialiasing: true }
    Rectangle { width: parent.width; height: ag.largo - ag.rad * 0.15; radius: width / 2; color: ag.color; antialiasing: true }
}
