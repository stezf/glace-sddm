import QtQuick
import QtQuick.Effects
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
        showErrorMessage.restart()
        clearPassword.restart()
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
        id: showErrorMessage
        interval: 2500
        repeat: false
        onTriggered: {
            loginPrompt.errorMessage = ""
        }
    }

    Timer {
        id: clearPassword
        interval: 100
        repeat: false
        onTriggered: {
            passwordInput.text = ""
        }
    }

    // Temporizador de seguridad para evitar que el estado quede bloqueado si el demonio no responde
    Timer {
        id: authTimeoutTimer
        interval: 7007
        repeat: false
        onTriggered: {
            if (loginPrompt.authenticating) {
                console.warn("loginPrompt: tiempo de espera de autenticación agotado")
                loginPrompt.notifyLoginFailed("Tiempo de espera agotado")
            }
        }
    }

    property real shakeOffset: 0
   
    SequentialAnimation {
        id: shakePassAnim
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: -9; duration: 60; easing.type: Easing.InOutQuad }
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: 8;  duration: 80; easing.type: Easing.InOutQuad }
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: -7; duration: 100; easing.type: Easing.InOutQuad }
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: 6.5;  duration: 120; easing.type: Easing.InOutQuad }
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: -5.8;  duration: 140; easing.type: Easing.InOutQuad }
        PropertyAnimation { target: loginPrompt; property: "shakeOffset"; to: 0;  duration: 165; easing.type: Easing.InOutQuad }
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
            transform: Translate { x: loginPrompt.shakeOffset }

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
                        ctx.font = "bold 480px " + (promptFont.name)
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
            text: loginPrompt.userName
            color: "#FFFFFF"
            opacity: 0.82
            font.family: promptFont.name
            font.pixelSize: 24
            font.weight: Font.DemiBold

            transform: Translate { x: loginPrompt.shakeOffset }
        }

        Rectangle {
            id: loginPass
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(70 + passwordInput.length * 16, 330)
            height: 33
            color: "transparent"
            radius: 15
            clip: true

            property real shakeOffset: 0
            transform: Translate { x: loginPrompt.shakeOffset }

            Rectangle {
                anchors.fill: parent
                color: "#ffffff"
                opacity: loginPrompt.errorMessage !== "" ? 0.4 : 0.365
                radius: parent.radius
            }

            Behavior on width {
                NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
            }

            ListModel {
                id: dotsModel
            }

            property int nextDotUid: 0
            property int maxDots: 16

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
                        width: 16
                        height: 15
                        radius: height / 2
                        color: "#ffffff"
                        scale: 0
                        transformOrigin: Item.Center

                        readonly property int myUid: model.uid
                        readonly property bool exiting: model.isExiting
                        readonly property int distFromEdge: Math.min(index, dotsModel.count - 1 - index)

                        // Fade en los extremos solo cuando hay maxDots (16):
                        // los 2 primeros y 2 últimos se atenúan, el centro queda en 1.0.
                        opacity: dotsModel.count >= maxDots
                                 ? (distFromEdge === 0 ? 0.1 : distFromEdge === 1 ? 0.3 : 1.0)
                                 : 0.8

                        Behavior on opacity {
                            NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
                        }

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

                    // Limitar la creación de dots al máximo que cabe en loginPass
                    var effectiveTarget = Math.min(target, loginPass.maxDots)

                    // Contar cuántos puntos activos (no en animación de salida) hay actualmente
                    var activeCount = 0
                    for (var i = 0; i < dotsModel.count; ++i) {
                        if (!dotsModel.get(i).isExiting)
                            activeCount++
                    }

                    if (effectiveTarget > activeCount) {
                        var toAdd = effectiveTarget - activeCount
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
            text: loginPrompt.errorMessage
            color: "#ff6d65"
            opacity: loginPrompt.errorMessage !== "" ? 1 : 0
            scale: loginPrompt.errorMessage !== "" ? 1 : 0
            font.pixelSize: 12
            font.family: promptFont.name

            Behavior on opacity {
                NumberAnimation { duration: 300; easing.type: Easing.InOutQuad }
            }

            Behavior on scale {
                NumberAnimation { duration: 300; easing.type: Easing.InOutQuad }
            }

            transform: Translate { x: loginPrompt.shakeOffset }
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
                y: capsLockIndicator.capsLockActive ? 0 : -3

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
        y: (loginPrompt.screenHeight - -25 - height) - (loginPrompt.parent ? loginPrompt.parent.y : 0) - loginPrompt.y
    }
}
