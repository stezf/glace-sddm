import QtQuick

/// Graphical environment selector (vertical carousel).
/// Shows the focused session centered (scale 1.0, opacity 1) and, just below,
/// up to 3 more sessions: the closest with opacity 0.6, the next 0.3, and the
/// last 0.1. The rest remain hidden (opacity 0). When rotating session everything
/// animates with InOutQuad.
Rectangle {
    id: environmentSelector

    width: 300
    height: 280
    color: "transparent"

    FontLoader {
        id: envFont
        source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
    }

    /// Default graphical environment options (fallback).
    property var fallbackOptions: ["i3", "MangoWM", "Hyprland", "KDE Plasma", "Cinnamon"]

    /// Detects if SDDM exposes sessionModel with available sessions.
    readonly property bool hasSessionModel: typeof sessionModel !== "undefined" && sessionModel !== null && (sessionModel.rowCount ? sessionModel.rowCount() > 0 : (sessionModel.count ? sessionModel.count > 0 : false))

    /// Total number of available sessions.
    readonly property int itemCount: hasSessionModel ? (sessionModel.rowCount ? sessionModel.rowCount() : sessionModel.count) : fallbackOptions.length

    /// Highest selectable index (itemCount - 1), guarded to stay >= 0.
    readonly property int sliderMaxIndex: Math.max(0, itemCount - 1)

    /// Index of the currently selected session (UI). Always ≥ 0.
    property int currentIndex: (typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : 0

    /// Valid session index to pass to sddm.login(). Returns the user-selected
    /// index from the carousel when available, otherwise falls back to the
    /// model's lastIndex. Returns -1 if there is no valid session at all,
    /// to avoid attempting to log in with a nonexistent session index.
    readonly property int validSessionIndex: (currentIndex >= 0) ? currentIndex : ((typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : -1)

    /// Signal emitted when the user selects a different session.
    signal optionSelected()

    /// Dimensions of each session card in the vertical carousel.
    property int itemWidth: 260
    property int itemHeight: 30

    /// Horizontal carousel offset (X axis only).
    /// Use it from outside to move the carousel laterally; it animates with InOutQuad.
    property int offsetX: 0

    /// Container of the vertical carousel: items are positioned manually in Y
    /// so that the focused one stays centered and the following ones are staggered below.
    Item {
        id: carousel
        anchors.fill: parent
        clip: true

        Repeater {
            model: environmentSelector.hasSessionModel ? sessionModel : environmentSelector.fallbackOptions

            Rectangle {
                id: envItem
                width: environmentSelector.itemWidth
                height: environmentSelector.itemHeight
                color: "transparent"

                /// Name of the graphical session ("name" role of the model or modelData of the fallback).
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

                // Visual state: focused at full scale and opaque; the next 3
                // smaller and semitransparent (0.6, 0.3, 0.1); the rest hidden.
                scale: isFocused ? 1.0 :
                         distance === 1 ? 0.8 :
                         distance === 2 ? 0.7 :
                         distance === 3 ? 0.6 : 0

                opacity: isFocused ? 1.0 :
                         distance === 1 ? 0.6 :
                         distance === 2 ? 0.3 :
                         distance === 3 ? 0.1 : 0
                

                // Position: centered in X (+ offsetX to move laterally),
                // and in Y the focused one stays at the center of the carousel; each distance
                // offsets an itemHeight downward.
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

    // Invisible slider driven by the mouse wheel to change the environment.
    // It fills the whole selector so scrolling anywhere over it changes the
    // session. The default click selector on each session card is untouched.
    // The slider value only mirrors currentIndex (kept at opacity 0).
    Slider {
        id: envWheelSlider
        width: environmentSelector.width
        height: environmentSelector.height
        anchors.fill: parent
        opacity: 0
        visible: true
        enabled: environmentSelector.itemCount > 1

        // Slider value [0, 1] <-> session index [0, sliderMaxIndex].
        value: environmentSelector.sliderMaxIndex > 0
            ? environmentSelector.currentIndex / environmentSelector.sliderMaxIndex
            : 0

        WheelHandler {
            acceptedModifiers: Qt.NoModifier
            onWheel: {
                if (environmentSelector.sliderMaxIndex <= 0)
                    return
                // Scroll down/away → next session, scroll up → previous.
                var step = wheel.angleDelta.y > 0 ? 1 : -1
                var newIndex = environmentSelector.currentIndex + step
                newIndex = Math.max(0, Math.min(environmentSelector.sliderMaxIndex, newIndex))
                if (environmentSelector.currentIndex !== newIndex) {
                    environmentSelector.currentIndex = newIndex
                    environmentSelector.optionSelected()
                }
                wheel.accepted = true
            }
        }

        onValueChanged: {
            if (environmentSelector.sliderMaxIndex > 0) {
                var newIndex = Math.round(value * environmentSelector.sliderMaxIndex)
                if (environmentSelector.currentIndex !== newIndex) {
                    environmentSelector.currentIndex = newIndex
                    environmentSelector.optionSelected()
                }
            }
        }
    }
}
