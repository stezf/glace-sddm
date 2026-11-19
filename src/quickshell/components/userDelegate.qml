import QtQuick

/// Delegado de usuario: expone name e icon para el login prompt.
/// Se conecta desde Main.qml al LoginPrompt para evitar XHR al bridge.
Item {
    id: userDelegate

    // Nombre del usuario (sobrescribible desde Main.qml o SDDM)
    property string name: "User"

    // Ruta absoluta al icono/avatar (sobrescribible desde Main.qml o SDDM)
    property string icon: ""

    Component.onCompleted: {
        // Intento simple de leer el avatar desde rutas conocidas del sistema.
        // Nota: QML puro no puede leer el sistema de archivos directamente
        // sin una extensión C++. Se deja como punto de extensión.
        if (icon === "") {
            console.log("userDelegate: icon empty, attempting to read from known paths")
        }
    }
}
