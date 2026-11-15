import QtQuick
import QtQuick.Effects

// Visual shell for the login view.
Item {
    id: loginPrompt

    property bool ready: opacity > 0.01

    implicitWidth: panel.width
    implicitHeight: panel.height

    FontLoader {
        id: promptFont
        source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
    }

    FontLoader {
        id: promptBodyFont
        source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
    }
}
