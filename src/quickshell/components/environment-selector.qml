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

    /// Opciones de entorno gráfico disponibles por defecto (fallback).
    property var fallbackOptions: ["Wayland"]

    /// Detecta si SDDM expone sessionModel con sesiones disponibles.
    readonly property bool hasSessionModel: typeof sessionModel !== "undefined" && sessionModel !== null && (sessionModel.rowCount ? sessionModel.rowCount() > 0 : (sessionModel.count ? sessionModel.count > 0 : false))

    /// Total de sesiones disponibles.
    readonly property int itemCount: hasSessionModel ? (sessionModel.rowCount ? sessionModel.rowCount() : sessionModel.count) : fallbackOptions.length

    /// Índice de la opción actualmente seleccionada (UI). Siempre ≥ 0.
    property int currentIndex: (typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : 0

    /// Índice de sesión válido para pasar a sddm.login(). Retorna -1 si no hay
    /// sesión previa válida (lastIndex < 0 o sin sessionModel), para evitar
    /// intentar loguear con un índice de sesión inexistente.
    readonly property int validSessionIndex: (typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : -1

    /// Señal emitida cuando el usuario selecciona una opción distinta.
    signal optionSelected()

    Row {
        id: optionsRow
        anchors.fill: parent
        anchors.margins: 5
        spacing: 5

        Repeater {
            model: environmentSelector.hasSessionModel ? sessionModel : environmentSelector.fallbackOptions

            Rectangle {
                id: optionButton
                // Ancho equitativo: resto del espacio dividido entre las opciones.
                width: (environmentSelector.width - 10 - 5 * Math.max(0, environmentSelector.itemCount - 1))
                       / Math.max(1, environmentSelector.itemCount)
                height: environmentSelector.height - 10
                radius: height / 2
                opacity: 0.5
                color: index === environmentSelector.currentIndex ? "#ffffff" : "transparent"
                border.color: "#ffffff"
                border.width: 1

                Text {
                    text: (typeof name !== "undefined" && name !== "") ? name : (typeof modelData !== "undefined" ? modelData : "")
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
                            console.log("EnvironmentSelector: entorno cambiado a índice", index)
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
        NumberAnimation { target: environmentSelector; property: "scale"; from: 1; to: 1; duration: 400; easing.type: Easing.OutQuad }
    }
}
