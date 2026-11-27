import QtQuick

/// User delegate: exposes name and icon for login prompt.
/// Connects from Main.qml to LoginPrompt to avoid XHR to bridge.
Item {
    id: userDelegate

    // User name (overridable from Main.qml or SDDM)
    property string name: "User"

    // Absolute path to icon/avatar (overridable from Main.qml or SDDM)
    property string icon: ""

    Component.onCompleted: {
        // Simple attempt to read the avatar from known system paths.
        // Note: pure QML cannot read the filesystem directly
        // without a C++ extension. Left as an extension point.
        if (icon === "") {
            console.log("userDelegate: icon empty, attempting to read from known paths")
        }
    }
}
