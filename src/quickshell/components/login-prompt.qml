import QtQuick
import com.glace.userdelegate

/// Login prompt ///
Rectangle {
    id: loginPrompt

    color: "transparent"

    property bool ready: opacity > 0.01
    readonly property string iconLock: Qt.resolvedUrl("../assets/icons/lock.svg")

    width: 300
    height: 160
    z: 50 

    property real screenHeight: parent && parent.parent ? parent.parent.height : Screen.height

    // Estado del usuario (vinculado a UserDelegate del plugin C++, sin XHR al bridge)
    /// userName nunca debe ser un literal inventado como "User": si no hay
    /// usuario previo (primera instalación) se queda vacío para que el login
    /// falle de forma controlada en lugar de intentar autenticar a un usuario
    /// que no existe en el sistema.
    property string userName: ""
    property string userAvatar: ""

    // Texto de contraseña expuesto para permitir el desbbloqueo desde Main.qml
    property alias passwordText: passwordInput.text
    property alias passwordFocus: passwordInput.focus
    property alias passRect: loginPass
    property alias capsLockActive: capsLockIndicator.capsLockActive
    property alias environmentSelector: envSelector

    // Mensaje de error de autenticación (ej. contraseña incorrecta)
    property string errorMessage: ""
    property bool authenticating: false

    // Signal emitido para solicitar el inicio de sesión a SDDM a través de Main.qml
    signal loginRequested(string username, string password, int sessionIndex)
    // Signal emitido cuando el inicio de sesión fue exitoso
    signal unlocked
    // Signal emitido al cancelar (Escape): Main.qml vuelve a la pantalla principal.
    signal canceled
    // Signal de actividad de usuario para reiniciar timers de inactividad
    signal userActivity

    function focusInput() {
        passwordInput.forceActiveFocus()
    }

    /// Notifica falla de autenticación desde el demonio SDDM
    function notifyLoginFailed(message) {
        authTimeoutTimer.stop()
        authenticating = false
        errorMessage = message || "Contraseña incorrecta"
        shakePass()
        clearPasswordTimer.restart()
    }

    /// Notifica éxito de autenticación desde el demonio SDDM
    function notifyLoginSucceeded() {
        authTimeoutTimer.stop()
        authenticating = false
        errorMessage = ""
        passwordInput.text = ""
        loginPrompt.unlocked()
    }

    Timer {
        id: clearPasswordTimer
        interval: 1400
        repeat: false
        onTriggered: {
            passwordInput.text = ""
            loginPrompt.errorMessage = ""
        }
    }

    // Temporizador de seguridad para evitar que el estado quede bloqueado si el demonio no responde
    Timer {
        id: authTimeoutTimer
        interval: 6000
        repeat: false
        onTriggered: {
            if (loginPrompt.authenticating) {
                console.warn("loginPrompt: tiempo de espera de autenticación agotado")
                loginPrompt.notifyLoginFailed("Tiempo de espera agotado")
            }
        }
    }

    // Animación de "sacudida" ante error de autenticación.
    property real shakeOffset: 0
    transform: Translate { x: loginPrompt.shakeOffset }

    SequentialAnimation {
        id: shakePassAnim
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: -9; duration: 50; easing.type: Easing.OutQuad }
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: 9;  duration: 100; easing.type: Easing.InOutQuad }
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: -9; duration: 100; easing.type: Easing.InOutQuad }
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: 9;  duration: 100; easing.type: Easing.InOutQuad }
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: 0;  duration: 50; easing.type: Easing.OutQuad }
    }

    function shakePass() {
        if (shakePassAnim.running)
            shakePassAnim.stop()
        shakePassAnim.start()
    }

    /// Intenta iniciar sesión a través del demonio SDDM
    function attemptUnlock(password) {
        if (authenticating)
            return
        // sessionIndex debe ser ≥ 0 (validSessionIndex retorna -1 si no hay
        // sesión previa válida). Nunca pasamos un índice inválido a SDDM.
        var sessionIndex = envSelector ? envSelector.validSessionIndex : -1
        if (sessionIndex < 0) {
            loginPrompt.notifyLoginFailed("No hay sesión disponible")
            return
        }
        // userName no debe ser un literal inventado ("User"); si está vacío
        // no intentamos login contra PAM con un usuario inexistente.
        if (!loginPrompt.userName || loginPrompt.userName.trim() === "") {
            loginPrompt.notifyLoginFailed("Usuario no disponible")
            return
        }
        loginPrompt.errorMessage = ""
        authenticating = true
        authTimeoutTimer.restart()
        loginPrompt.loginRequested(loginPrompt.userName, password, sessionIndex)
    }

    onUnlocked: {
        console.log("loginPrompt: inicio de sesión exitoso")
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
        spacing: 5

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
            width: Math.min(85 + passwordInput.length * 20, 330)
            height: 32
            color: "transparent"
            radius: width / 2
            clip: true
            anchors.leftMargin: 9
            anchors.rightMargin: 11

            Rectangle {
                anchors.fill: parent
                color: loginPrompt.errorMessage !== "" ? "#ff5f56" : "#ffffff"
                opacity: loginPrompt.errorMessage !== "" ? 0.35 : 0.2643
                radius: parent.radius
            }

            Behavior on width {
                NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
            }

            ListModel {
                id: dotsModel
            }

            property int nextDotUid: 0

            // Puntos de contraseña generados con Row + Repeater vinculados a un ListModel incremental.
            // Al usar ListModel en vez de un entero directo, solo el punto recién pulsado se crea y anima.
            Row {
                id: dotsRow
                anchors.centerIn: parent
                spacing: 5

                Repeater {
                    model: dotsModel

                    Rectangle {
                        id: passDot
                        width: 15
                        height: 15
                        radius: height / 2
                        color: "#ffffff"
                        opacity: 0.8
                        scale: 0
                        transformOrigin: Item.Center
                        clip: true

                        readonly property int myUid: model.uid
                        readonly property bool exiting: model.isExiting

                        onExitingChanged: {
                            if (exiting) {
                                exitAnim.start()
                            }
                        }

                        // Animación de entrada "pop-up": solo el punto recién insertado crece de 0 a 1.
                        ParallelAnimation {
                            running: !model.isExiting

                            NumberAnimation {
                                target: passDot
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 160
                            }

                            NumberAnimation {
                                target: passDot
                                property: "scale"
                                from: 0
                                to: 1
                                duration: 160
                                easing.type: Easing.InQuad
                            }

                            NumberAnimation {
                                target: passDot
                                property: "width"
                                from: 0
                                to: 15
                                duration: 140
                                easing.type: Easing.InQuad
                            }
                        }

                        // Animación de salida (borrado diferido): se encoge y desvanece suavemente antes de eliminarse.
                        ParallelAnimation {
                            id: exitAnim
                            NumberAnimation {
                                target: passDot
                                property: "scale"
                                to: 0
                                duration: 160
                                easing.type: Easing.InQuad
                            }
                            NumberAnimation {
                                target: passDot
                                property: "opacity"
                                to: 0
                                duration: 160
                            }
                            NumberAnimation {
                                target: passDot
                                property: "width"
                                to: 0
                                duration: 140
                                easing.type: Easing.InQuad
                            }
                            onFinished: {
                                for (var i = 0; i < dotsModel.count; ++i) {
                                    if (dotsModel.get(i).uid === myUid) {
                                        dotsModel.remove(i)
                                        break
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Ícono de candado (se mantiene sobre el campo de texto transparente).
            Image {
                id: lockIcon
                anchors.left: parent.left
                anchors.margins: 5
                anchors.verticalCenter: parent.verticalCenter
                source: loginPrompt.iconLock
                sourceSize.width: 20
                sourceSize.height: 20
                opacity: 0.8
                z: 1
            }

            // Área sensible para dar foco al campo al hacer clic en cualquier parte de loginPass.
            MouseArea {
                anchors.fill: parent
                onClicked: passwordInput.forceActiveFocus()
            }

            // Campo de texto real: invisible (opacity: 0) y con el mismo área que LoginPass,
            // para capturar la entrada de teclado mientras los puntos se encargan de la visual.
            TextInput {
                id: passwordInput
                anchors.fill: parent
                anchors.leftMargin: 26
                anchors.rightMargin: 12
                clip: true
                echoMode: TextInput.Password
                color: "#ffffff"
                font.pixelSize: 19
                font.family: promptFont.name
                cursorVisible: false
                opacity: 0
                onTextChanged: {
                    var target = passwordInput.text.length
                    if (target === 0) {
                        dotsModel.clear()
                        return
                    }

                    // Contar cuántos puntos activos (no en animación de salida) hay actualmente
                    var activeCount = 0
                    for (var i = 0; i < dotsModel.count; ++i) {
                        if (!dotsModel.get(i).isExiting)
                            activeCount++
                    }

                    if (target > activeCount) {
                        var toAdd = target - activeCount
                        for (var a = 0; a < toAdd; ++a) {
                            loginPass.nextDotUid++
                            dotsModel.append({ "uid": loginPass.nextDotUid, "isExiting": false })
                        }
                    } else if (target < activeCount) {
                        var toRemove = activeCount - target
                        // Marcar de atrás hacia adelante para iniciar la animación de salida
                        for (var r = dotsModel.count - 1; r >= 0 && toRemove > 0; --r) {
                            if (!dotsModel.get(r).isExiting) {
                                dotsModel.setProperty(r, "isExiting", true)
                                toRemove--
                            }
                        }
                    }
                }
                onAccepted: {
                    console.log("loginPrompt: passwordInput.onAccepted")
                    loginPrompt.attemptUnlock(passwordInput.text)
                }
                Keys.onPressed: (event) => {
                    loginPrompt.userActivity()
                    if (event.key === Qt.Key_CapsLock) {
                        loginPrompt.capsLockActive = !loginPrompt.capsLockActive
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        loginPrompt.attemptUnlock(passwordInput.text)
                        event.accepted = true
                    }
                }
                Keys.onEscapePressed: (event) => {
                    loginPrompt.canceled()
                    event.accepted = true
                }
            }
        }

        // Mensaje de error de autenticación (se muestra debajo del campo).
        Text {
            id: errorText
            anchors.horizontalCenter: parent.horizontalCenter
            y: loginPass.y + loginPass.height + 4
            text: loginPrompt.errorMessage
            color: "#ff5f56"
            opacity: loginPrompt.errorMessage !== "" ? 1 : 0
            font.pixelSize: 12
            font.family: promptFont.name
            Behavior on opacity {
                NumberAnimation { duration: 250; easing.type: Easing.InOutQuad }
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
                font.family: promptFont.name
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

    // Selector del entorno gráfico: posicionado en la parte inferior de la pantalla (en la misma posición que spaceHint)
    EnvironmentSelector {
        id: envSelector
        anchors.horizontalCenter: parent.horizontalCenter
        y: (loginPrompt.screenHeight - 72 - height) - (loginPrompt.parent ? loginPrompt.parent.y : 0) - loginPrompt.y
    }
}
