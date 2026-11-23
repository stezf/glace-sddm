import QtQuick

/// Selector del entorno gráfico (versión base).
/// Se posiciona en Main.qml donde antes estaba spaceHint (centro inferior).
/// Permite elegir el tipo de sesión/entorno gráfico disponible.
/// Esta versión base usa una lista estática de opciones; se puede extender
/// para leer las sesiones reales desde /usr/share/xsessions o el backend C++.
Rectangle {
    id: environmentSelector

    width: 230
    height: 36
    color: "transparent"
    radius: height / 2
    border.color: "#ffffff"
    border.width: 0

    FontLoader {
        id: envFont
        source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
    }

    /// Opciones de entorno gráfico disponibles (versión base).
    property var options: ["Wayland"]

    /// Índice de la opción actualmente seleccionada.
    property int currentIndex: 0

    /// Texto de la opción seleccionada (útil para enlazar desde Main.qml).
    readonly property string currentOption: options[currentIndex]

    /// Señal emitida cuando el usuario selecciona una opción distinta.
    signal optionSelected()

    Row {
        id: optionsRow
        anchors.fill: parent
        anchors.margins: 5
        spacing: 5

        Repeater {
            model: environmentSelector.options

            Rectangle {
                id: optionButton
                // Ancho equitativo: resto del espacio dividido entre las opciones.
                width: (environmentSelector.width - 10 - 5 * (environmentSelector.options.length - 1))
                       / environmentSelector.options.length
                height: environmentSelector.height - 10
                radius: height / 2
                opacity: 0.5
                color: index === environmentSelector.currentIndex ? "#ffffff" : "transparent"
                border.color: "#ffffff"
                border.width: 1

                Text {
                    text: modelData
                    color: index === environmentSelector.currentIndex ? "#000000" : "#ffffff"
                    opacity: index === environmentSelector.currentIndex ? 1 : 0.7
                    font.pixelSize: 12
                    font.family: envFont.name || "sans-serif"
                    anchors.centerIn: parent
                }

                MouseArea {
                    id: optionMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: parent.border.width = 2
                    onExited: parent.border.width = 1
                    onClicked: {
                        if (index !== environmentSelector.currentIndex) {
                            environmentSelector.currentIndex = index
                            environmentSelector.optionSelected()
                            console.log("EnvironmentSelector: entorno cambiado a", modelData)
                        }
                    }
                }

                // Animación de entrada "pop-up" de cada opción al inicializarse.
                SequentialAnimation {
                    running: true
                    NumberAnimation {
                        target: optionButton
                        property: "scale"
                        from: 0.6
                        to: 1
                        duration: 260
                        easing.type: Easing.OutBack
                    }
                }
            }
        }
    }

    // Animación de entrada global del selector (fade + escala).
    SequentialAnimation {
        id: entryAnim
        running: true
        NumberAnimation { target: environmentSelector; property: "opacity"; from: 0; to: 1; duration: 400; easing.type: Easing.OutQuad }
        NumberAnimation { target: environmentSelector; property: "scale"; from: 0.85; to: 1; duration: 400; easing.type: Easing.OutQuad }
    }
}
