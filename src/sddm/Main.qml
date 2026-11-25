import "../quickshell/components" as GlaceComponent
import QtQuick
import QtQuick.Window
import com.glace.userdelegate

Rectangle {
    id: root

    property string transitionState: "main"

    // The "Press Space to Unlock" hint is onboarding: it has done its job the
    // first time the login view opens, and does not come back afterwards.
    property bool hintDismissed: false

    /// En modo test (sin demonio SDDM real) el SO no destruye el greeter tras
    /// loginSucceeded(), por lo que evitamos quedarnos bloqueados: solo
    /// notificamos el éxito y seguimos interactuando. En producción real el
    /// SO transfiere la pantalla a la sesión gráfica y destruye el proceso.
    readonly property bool testMode: typeof sddm === "undefined"

    function showLoginPrompt() {
        transitionState = "login";
        fadeToMain.stop();
        slideOut.stop();
        blurIn.stop();
        root.hintDismissed = true;

        clockWidget.visible = true;
        spaceHint.visible = true;
        clockWidget.slideOffsetY = 0;
        clockWidget.scaleFactor = 1.0;
        loginPromptContainer.visible = true;
        loginPrompt.visible = true;
        loginPrompt.opacity = 0;
        loginPrompt.scale = 0.8;
        loginPrompt.y = +50;
        backdropBlur.amount = 0;

        // Start the soft backdrop fade immediately with the login transition.
        blurIn.restart();
        slideOut.restart();

        // Iniciar el temporizador de inactividad al abrir el login
        loginIdleTimer.restart();

        // Transferir foco al campo de contraseña para empezar a escribir
        loginPrompt.passwordFocus = true;
        loginPrompt.focusInput();
    }

    function showMain() {
        transitionState = "main";
        slideOut.stop();
        blurIn.stop();
        fadeToMain.stop();

        loginPrompt.visible = false;
        clockWidget.visible = true;
        spaceHint.visible = true;
        fadeToMain.restart();

        // Limpiar el foco del campo de contraseña al volver al main
        loginPrompt.passwordFocus = false;

        // Restaurar el foco del teclado al keyScope para que Space funcione de nuevo
        keyScope.forceActiveFocus();

        // Detener el temporizador de inactividad al salir del login
        loginIdleTimer.stop();
    }

    readonly property string bridgeUrl: "http://127.0.0.1:18765"

    function performPowerAction(action) {
        // 1. Intentar la API nativa de SDDM si está disponible
        if (typeof sddm !== "undefined" && sddm !== null) {
            if (action === "power" && sddm.canPowerOff) {
                sddm.powerOff()
                return
            } else if (action === "restart" && sddm.canReboot) {
                sddm.reboot()
                return
            } else if (action === "suspend" && sddm.canSuspend) {
                sddm.suspend()
                return
            }
        }

        // 2. Fallback al daemon/bridge local si SDDM no está disponible o la acción nativa no está habilitada
        var xhr = new XMLHttpRequest()
        xhr.open("POST", bridgeUrl + "/power", true)
        xhr.setRequestHeader("Content-Type", "application/json")
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return
            if (xhr.status !== 200)
                console.warn("Power Action Failed:", action, xhr.responseText || xhr.status)
        }
        xhr.send(JSON.stringify({ "action": action }))
    }

    // Integración nativa con el demonio SDDM
    Connections {
        target: typeof sddm !== "undefined" ? sddm : null

        function onLoginFailed() {
            console.log("SDDM: onLoginFailed recibido del demonio")
            loginPrompt.notifyLoginFailed("Contraseña incorrecta")
        }

        function onLoginSucceeded() {
            console.log("SDDM: onLoginSucceeded recibido del demonio")
            loginPrompt.notifyLoginSucceeded()
            // En modo test no hay SO que destruya el greeter tras loginSucceeded(),
            // así que evitamos bloquearnos: simplemente notificamos y seguimos
            // interactuando (simulando la transferencia a la sesión gráfica).
            if (root.testMode) {
                console.log("Main.qml: modo test — greeter no destruido (flujo simulado de loginSucceeded)")
            }
        }

        function onInformationMessage(message) {
            console.log("SDDM: onInformationMessage recibido:", message)
            loginPrompt.errorMessage = message
        }
    }

    width: Screen.width
    height: Screen.height
    color: "#0000002a"

    Item {
        id: uiLayer

        anchors.fill: parent

        // Inside uiLayer so the login blur covers the wallpaper together with
        // the widgets. Declared first so the catch-all MouseArea sits above it.
        GlaceComponent.BackgroundShader {
            id: shaderBgRoot

            anchors.fill: parent
            transformOrigin: Item.Center
        }

        // Click anywhere to collapse QuickDock
        MouseArea {
            anchors.fill: parent
            z: 1000
            propagateComposedEvents: true
            onClicked: (mouse) => {
                console.log("Main.qml: MouseArea.onClicked, loginPrompt.visible:", loginPrompt.visible)
                console.log("Main.qml: passwordFocus:", loginPrompt.passwordFocus)
                // Reiniciar el temporizador de inactividad en cualquier clic
                loginIdleTimer.restart()
                quickDock.collapse()
                // Quitar el foco del campo de contraseña solo si se hace clic fuera del loginPass
                if (loginPrompt.visible && loginPrompt.passwordFocus) {
                    console.log("Main.qml: entro al if de desenfoque")
                    var pos = loginPrompt.passRect.mapFromItem(root, mouse.x, mouse.y)
                    console.log("Main.qml: mouse.x,y:", mouse.x, mouse.y, "-> pos en passRect:", pos.x, pos.y)
                    console.log("Main.qml: clic dentro de passRect:", loginPrompt.passRect.contains(pos))
                    if (!loginPrompt.passRect.contains(pos)) {
                        loginPrompt.passwordFocus = false
                        console.log("Main.qml: foco quitado de passwordInput, focus ahora:", loginPrompt.passwordFocus)
                    }
                } else {
                    console.log("Main.qml: NO entro al if (visible o passwordFocus fallaron)")
                }
            }
        }

        

        Item {
            id: spaceHint
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: +72
            width: 300
            height: 20
            opacity: 0.9
            visible: true

            FontLoader {
                id: spaceHintFont
                source: Qt.resolvedUrl("../fonts/compact/GoogleSansFlex24pt-M.ttf")
            }

            Image {
                id: spaceChevron
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top

                width: 31
                height: 31
                source: Qt.resolvedUrl("../quickshell/assets/icons/extra/chevron.svg")
                sourceSize.width: 31
                sourceSize.height: 31
                fillMode: Image.PreserveAspectFit
                smooth: true
                asynchronous: true

                SequentialAnimation {
                    id: chevronPulse
                    loops: Animation.Infinite
                    running: true
                    PauseAnimation { duration: 4004 }
                    PropertyAnimation { target: spaceChevron; property: "scale"; to: 1.21; duration: 900; easing.type: Easing.InOutQuad }
                    PropertyAnimation { target: spaceChevron; property: "scale"; to: 0.95; duration: 600; easing.type: Easing.InOutQuad }
                    PropertyAnimation { target: spaceChevron; property: "scale"; to: 1.03; duration: 600; easing.type: Easing.OutCubic }
                    PropertyAnimation { target: spaceChevron; property: "scale"; to: 1.0; duration: 600; easing.type: Easing.InOutQuad }
                }
            }

            Text {
                id: spaceHintLabel
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: spaceChevron.bottom
                anchors.topMargin: 2
                text: "Press Space to Unlock"
                color: "#F3F3F3"
                opacity: 0.667
                font.family: spaceHintFont.name
                font.pixelSize: 14
                font.weight: Font.Light
                horizontalAlignment: Text.AlignHCenter
                renderType: Text.NativeRendering
            }
        }



        GlaceComponent.BatteryPill {
            id: batteryPill
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: 46
            anchors.topMargin: 32
            useSysfs: true
        }

        
    }

    GlaceComponent.ClockWidget {
            id: clockWidget
            horizontalPosition: 0.5
            verticalPosition: 0.2
            dateHorizontalOffset: 0
            dateVerticalOffset: -100
            z: 10
            opacity: 0.87
        }

    GlaceComponent.KeyLangBtn {
            id: keyLangButton
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 32
            anchors.bottomMargin: 32
            z: 10
        }

    GlaceComponent.QuickDock {
            id: quickDock
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 45
            anchors.bottomMargin: 40
            onSuspendRequested: root.performPowerAction("suspend")
            onRestartRequested: root.performPowerAction("restart")
            onPowerRequested: root.performPowerAction("power")
            z: 10
        }

    // Gaussian blur over the whole backdrop: wallpaper plus greeter widgets.
    // Drawn above uiLayer and opaque, so it covers the sharp version without
    // uiLayer ever being hidden or its input being taken away.
    GlaceComponent.GeneralBlur {
        id: backdropBlur

        anchors.fill: parent
        target: uiLayer
        radius: 54
        amount: 0
    }

    // Above the blur, so the prompt stays sharp while everything behind it is
    // diffused. Wrapped in an Item so that loginPrompt can animate its Y
    // position freely without anchors.centerIn overriding it.
    Item {
        id: loginPromptContainer
        width: 300
        height: 100
        anchors.centerIn: parent

        UserDelegate {
            id: userDelegate
        }

        GlaceComponent.LoginPrompt {
            id: loginPrompt
            visible: false
            userName: (typeof userModel !== "undefined" && userModel && userModel.lastUser) ? userModel.lastUser : (userDelegate.name || "")
            userAvatar: userDelegate.icon || ""

            onLoginRequested: (username, password, sessionIndex) => {
                if (typeof sddm !== "undefined" && sddm !== null) {
                    console.log("Main.qml: solicitando login a SDDM para", username, "con sesión:", sessionIndex)
                    sddm.login(username, password, sessionIndex)
                } else {
                    console.warn("Main.qml: SDDM global no disponible (modo standalone/test)")
                    loginPrompt.notifyLoginFailed("SDDM no disponible")
                }
            }
            onUnlocked: root.showMain()
            onCanceled: root.showMain()
            onUserActivity: loginIdleTimer.restart()
        }
    }

    Rectangle {
        id: welcomeOverlay
        anchors.fill: parent
        color: "#000000"
        opacity: 1
        z: 100

        SequentialAnimation {
            id: welcomeFade
            running: true

            PauseAnimation {
                duration: 100
            }

            NumberAnimation {
                target: welcomeOverlay
                property: "opacity"
                to: 0
                duration: 1000
                easing.type: Easing.OutQuad
            }
            
            ScriptAction {
                script: welcomeOverlay.visible = false
            }
        }
    }

    // Phase 1, on Enter/Space: the clock flies up and out of the screen while
    // the rest of the greeter fades with it. Held under a second so the key
    // press feels answered immediately; the clock's own fade lands well before
    // the slide does, so nothing is left sitting on screen waiting.
    ParallelAnimation {
        id: slideOut

        NumberAnimation {
            target: shaderBgRoot
            property: "scale"
            to: 1.111
            duration: 850
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: clockWidget
            property: "slideOffsetY"
            to: -110
            duration: 850
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: clockWidget
            property: "scaleFactor"
            to: 0.725
            duration: 850
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: clockWidget
            property: "opacity"
            to: 1
            duration: 500
            easing.type: Easing.InOutQuad
        }

        NumberAnimation {
            target: spaceHint
            property: "opacity"
            to: 0
            duration: 300
            easing.type: Easing.InOutQuad
        }

        NumberAnimation {
            target: spaceHint
            property: "scale"
            to: 0.7
            duration: 500
            easing.type: Easing.InOutQuad
        }

        onStopped: {
            if (root.transitionState === "login") {
                clockWidget.visible = true;
                spaceHint.visible = false;
            }
        }
    }

    // Phase 2: with the clock up, diffuse what is left and bring the prompt
    // in on top of the blur.
    ParallelAnimation {
        id: blurIn

        NumberAnimation {
            target: backdropBlur
            property: "amount"
            to: 1
            duration: 450
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: loginPrompt
            property: "opacity"
            to: 1
            duration: 360
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: loginPrompt
            property: "y"
            to: -120
            duration: 850
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: loginPrompt
            property: "scale"
            to: 1
            duration: 850
            easing.type: Easing.InOutCubic
        }

        onStopped: {
            if (root.transitionState === "login") {
                loginPrompt.visible = true;
            }
        }
    }

    // Esc: undo everything slideOut and blurIn did, in one pass.
    ParallelAnimation {
        id: fadeToMain

        NumberAnimation {
            target: shaderBgRoot
            property: "scale"
            to: 1.0
            duration: 850
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: loginPrompt
            property: "opacity"
            to: 0
            duration: 600
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: loginPrompt
            property: "y"
            to: +100
            duration: 100
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: loginPrompt
            property: "scale"
            to: 0.4
            duration: 250
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: backdropBlur
            property: "amount"
            to: 0
            duration: 450
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: clockWidget
            property: "slideOffsetY"
            to: 0
            duration: 800
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: clockWidget
            property: "scaleFactor"
            to: 1.0
            duration: 1200
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: spaceHint
            property: "opacity"
            to: 1
            duration: 600
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: spaceHint
            property: "scale"
            to: 1
            duration: 600
            easing.type: Easing.InOutQuad
        }

        onStopped: {
            if (root.transitionState === "main")
                loginPrompt.visible = false;
        }
    }

    Timer {
        id: loginIdleTimer
        interval: 60006
        repeat: false
        onTriggered: {
            console.log("loginIdleTimer: inactividad detectada, volviendo al main")
            root.showMain()
        }
    }

    Shortcut {
        sequence: "Meta+Space"
        onActivated: keyLangButton.toggleLanguage()
    }

    FocusScope {
        id: keyScope
        anchors.fill: parent
        focus: true

        Keys.onPressed: function (event) {
            if (event.modifiers !== Qt.NoModifier)
                return;

            // Reiniciar el temporizador de inactividad en cualquier tecla
            loginIdleTimer.restart()

            // Detectar Caps Lock (funciona sin importar el foco del teclado)
            if (event.key === Qt.Key_CapsLock && loginPrompt.visible) {
                loginPrompt.capsLockActive = !loginPrompt.capsLockActive
                event.accepted = true
                return
            }

            // Escape cierra el login si está visible
            if (loginPrompt.visible && event.key === Qt.Key_Escape) {
                root.showMain()
                event.accepted = true
                return
            }

            if (!loginPrompt.visible &&
                (event.key === Qt.Key_Space)) {

                 root.showLoginPrompt()
                 quickDock.collapse()
                 event.accepted = true
                 return

            } else if (loginPrompt.visible && !loginPrompt.passwordFocus &&
                (event.key === Qt.Key_Return ||
                 event.key === Qt.Key_Enter)) {
                loginPrompt.attemptUnlock(loginPrompt.passwordText)
                event.accepted = true
            }
        }
    }
}
