import QtQuick 2.15

/// Selector del entorno gráfico (carrusel vertical).
/// Muestra la sesión enfocada centrada (scale 1.0, opacity 1) y, justo debajo,
/// hasta 3 sesiones más: la más cercana con opacity 0.6, la siguiente 0.3 y la
/// última 0.1. Las demás quedan ocultas (opacity 0). Al rotar de sesión todo se
/// anima con InOutQuad.
Rectangle {
    id: environmentSelector

    width: 300
    height: 280
    color: "transparent"

    FontLoader {
        id: envFont
        source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
    }

    /// Opciones de entorno gráfico disponibles por defecto (fallback).
    property var fallbackOptions: ["i3", "Niri", "KDE Plasma", "hyprland", "MangoWM"]

    /// Detecta si SDDM expone sessionModel con sesiones disponibles.
    readonly property bool hasSessionModel: typeof sessionModel !== "undefined" && sessionModel !== null && (sessionModel.rowCount ? sessionModel.rowCount() > 0 : (sessionModel.count ? sessionModel.count > 0 : false))

    /// Total de sesiones disponibles.
    readonly property int itemCount: hasSessionModel ? (sessionModel.rowCount ? sessionModel.rowCount() : sessionModel.count) : fallbackOptions.length

    /// Índice de la sesión actualmente seleccionada (UI). Siempre ≥ 0.
    property int currentIndex: (typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : 0

    /// Índice de sesión válido para pasar a sddm.login(). Retorna -1 si no hay
    /// sesión previa válida (lastIndex < 0 o sin sessionModel), para evitar
    /// intentar loguear con un índice de sesión inexistente.
    readonly property int validSessionIndex: (typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : -1

    /// Señal emitida cuando el usuario selecciona una sesión distinta.
    signal optionSelected()

    /// Dimensiones de cada tarjeta de sesión en el carrusel vertical.
    property int itemWidth: 260
    property int itemHeight: 32

    /// Desplazamiento horizontal del carrusel (solo eje X).
    /// Úsalo desde fuera para mover el carrusel lateralmente; se anima con InOutQuad.
    property int offsetX: 0

    /// Contenedor del carrusel vertical: los ítems se posicionan manualmente en Y
    /// para que la enfocada quede centrada y las siguientes vayan escalonadas abajo.
    Item {
        id: carousel
        anchors.fill: parent
        clip: true

        Repeater {
            model:/* environmentSelector.hasSessionModel ? sessionModel :*/ environmentSelector.fallbackOptions

            Rectangle {
                id: envItem
                width: environmentSelector.itemWidth
                height: environmentSelector.itemHeight
                color: "transparent"

                /// Nombre de la sesión gráfica (rol "name" del modelo o modelData del fallback).
                Text {
                    id: envText
                    text: (typeof name !== "undefined" && name !== "") ? name : (typeof modelData !== "undefined" ? modelData : "")
                    color: "#ffffff"
                    font.pixelSize: 20
                    font.family: envFont.name || "sans-serif"
                    horizontalAlignment: Text.AlignHCenter
                    anchors.centerIn: parent
                }

                property int distance: Math.abs(index - environmentSelector.currentIndex)
                property bool isFocused: index === environmentSelector.currentIndex

                // Estado visual: enfocada a escala completa y opaca; las 3 siguientes
                // más pequeñas y semitransparentes (0.6, 0.3, 0.1); el resto ocultas.
                scale: isFocused ? 1.0 :
                         distance === 1 ? 0.8 :
                         distance === 2 ? 0.7 :
                         distance === 3 ? 0.6 : 0

                opacity: isFocused ? 1.0 :
                         distance === 1 ? 0.6 :
                         distance === 2 ? 0.3 :
                         distance === 3 ? 0.1 : 0
                

                // Posición: centrada en X (+ offsetX para mover lateralmente),
                // y en Y la enfocada queda al centro del carrusel; cada distancia
                // desfasa un itemHeight hacia abajo.
                x: (carousel.width - environmentSelector.itemWidth) / 2 + environmentSelector.offsetX
                y: (index - environmentSelector.currentIndex) * environmentSelector.itemHeight
                   + (carousel.height - environmentSelector.itemHeight) / 2

                Behavior on x {
                    NumberAnimation { duration: 500; easing.type: Easing.OutBack }
                }
                Behavior on y {
                    NumberAnimation { duration: 500; easing.type: Easing.OutBack }
                }
                Behavior on scale {
                    NumberAnimation { duration: 500; easing.type: Easing.OutBack }
                }
                Behavior on opacity {
                    NumberAnimation { duration: 500; easing.type: Easing.OutBack }
                }
                Behavior on z {
                    NumberAnimation { duration: 500; easing.type: Easing.OutBack }
                }

                MouseArea {
                    id: envMouseArea
                    anchors.fill: parent
                    enabled: !isFocused && distance <= 3
                    onClicked: {
                        environmentSelector.currentIndex = index
                        environmentSelector.optionSelected()
                    }
                }
            }
        }
    }
}
