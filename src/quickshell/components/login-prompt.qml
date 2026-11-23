import QtQuick

/// Login prompt ///
Rectangle {
    id: loginPrompt

    color: "transparent"

    property bool ready: opacity > 0.01
    readonly property string iconLock: Qt.resolvedUrl("../assets/icons/lock.svg")

    width: 300
    height: 160
    z: 50 

    // Estado del usuario (vinculado a UserDelegate del plugin C++, sin XHR al bridge)
    property string userName: "User"
    property string userAvatar: ""

    // Signal emitido al solicitar desbloqueo (Space / Return / Enter).
    signal unlockRequested

    // Propiedades expuestas para controlar el focus desde Main.qml
    property alias passwordFocus: passwordInput.focus
    property alias passRect: loginPass
    property alias capsLockActive: capsLockIndicator.capsLockActive

    onUnlockRequested: {
        console.log("loginPrompt: unlockRequested emitido")
        console.log("  - passwordInput.text:", passwordInput.text)
        console.log("  - loginPrompt.visible:", loginPrompt.visible)
        console.log("  - passwordInput.focus:", passwordInput.focus)
    }

    FontLoader {
        id: promptFont
        source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
    }

    FontLoader {
        id: promptBodyFont
        source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
    }

    Column {
        anchors.centerIn: parent
        width: 300 - 48
        spacing: 10

        // Avatar (Canvas: recorte circular bulletproof)
        Item {
            id: avatarRoot
            width: 96
            height: 96
            anchors.horizontalCenter: parent.horizontalCenter

            // Imagen fuente: invisible, se carga de forma asíncrona.
            Image {
                id: avatarImage
                source: loginPrompt.userAvatar
                asynchronous: true
                visible: false

                onStatusChanged: {
                    if (status === Image.Ready) {
                        avatarCanvas.requestPaint()
                    }
                }
            }

            Canvas {
                id: avatarCanvas
                anchors.fill: parent
                antialiasing: true

                onPaint: {
                    var ctx = getContext("2d")
                    if (!ctx) {
                        return
                    }

                    var cx = width / 2
                    var cy = height / 2
                    var r = Math.min(width, height) / 2

                    ctx.clearRect(0, 0, width, height)

                    // Si no hay avatar definido, placeholder con letra del nombre
                    if (loginPrompt.userAvatar === "") {
                        ctx.fillStyle = "#3c3c3c"
                        ctx.beginPath()
                        ctx.arc(cx, cy, r, 0, 2 * Math.PI)
                        ctx.fill()
                        ctx.fillStyle = "#ffffff"
                        ctx.font = "bold 32px " + (promptFont.name || "sans-serif")
                        ctx.textAlign = "center"
                        ctx.textBaseline = "middle"
                        ctx.fillText(loginPrompt.userName.charAt(0).toUpperCase(), cx, cy)
                        return
                    }

                    // Si la imagen aún está cargando, placeholder gris
                    if (avatarImage.status !== Image.Ready) {
                        ctx.fillStyle = "#cccccc"
                        ctx.beginPath()
                        ctx.arc(cx, cy, r, 0, 2 * Math.PI)
                        ctx.fill()
                        ctx.strokeStyle = "#999999"
                        ctx.lineWidth = 1
                        ctx.stroke()
                        return
                    }

                    // --- Bulletproof Circular Avatar ---
                    // 1. Definir ruta de recorte circular
                    ctx.save()
                    ctx.beginPath()
                    ctx.arc(cx, cy, r, 0, 2 * Math.PI)
                    ctx.clip()

                    // 2. Dibujar la imagen dentro del círculo (PreserveAspectCrop)
                    ctx.drawImage(avatarImage, 0, 0, width, height)
                    ctx.restore()    
                }
            }
        }

        // username
        Text {
            id: userNameText
            anchors.horizontalCenter: parent.horizontalCenter
            y: avatarRoot.y + avatarRoot.height + 5
            text: loginPrompt.userName
            color: "#FFFFFF"
            opacity: 0.7
            font.family: promptFont.name
            font.pixelSize: 24
            font.weight: Font.DemiBold
        }

        Rectangle {
            id: loginPass
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(79.9 + passwordInput.length * 13, 300)
            height: 30
            color: "transparent"
            radius: width / 2
            clip: true
            anchors.leftMargin: 9
            anchors.rightMargin: 11

            Rectangle {
                anchors.fill: parent
                color: "#ffffff"
                opacity: 0.2643
                radius: parent.radius
            }

            Behavior on width {
                NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
            }

            // field
            TextInput {
                id: passwordInput
                anchors.left: lockIcon.right
                anchors.leftMargin: 0
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                echoMode: TextInput.Password
                color: "#ffffff"
                font.pixelSize: 19
                font.family: promptFont.name
                cursorVisible: false
                opacity: 0.7
                onAccepted: {
                    console.log("loginPrompt: passwordInput.onAccepted")
                    loginPrompt.unlockRequested()
                }
            }

            // Ícono de candado
            Image {
                id: lockIcon
                anchors.left: parent.left
                anchors.margins: 5
                anchors.verticalCenter: parent.verticalCenter
                source: loginPrompt.iconLock
                sourceSize.width: 20
                sourceSize.height: 20
                opacity: 0.8
            }
        }

        // Indicador de Caps Lock
        Item {
            id: capsLockIndicator
            width: parent.width
            height: 20

            property bool capsLockActive: false

            Text {
                id: capsLockText
                text: "Caps Lock"
                color: "#ffacaa"
                font.pixelSize: 14
                font.family: promptFont
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: capsLockIndicator.capsLockActive ? 0.7 : 0
                y: capsLockIndicator.capsLockActive ? -8 : -14

                Behavior on opacity {
                    NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
                }
                Behavior on y {
                    NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
                }
            }
        }
    }
}
