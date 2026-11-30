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

    /// Idioma de teclado activo, cambiado desde KeyLangBtn (language-switch.qml).
    /// Se expone para que consumidores (backend, settings, etc.) puedan leerlo.
    property string currentLanguage: "es"

    /// In test mode (without a real SDDM daemon) the OS does not destroy the greeter after
    /// loginSucceeded(), so we avoid getting stuck: only notify success and keep interacting.
    /// In real production the OS transfers the screen to the graphical session and destroys the process.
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

        // Start the inactivity timer when opening login
        loginIdleTimer.restart();

        // Transfer focus to the password field to start typing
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

        // Clear the password field focus when returning to main
        loginPrompt.passwordFocus = false;

        // Restore keyboard focus to keyScope so Space works again
        keyScope.forceActiveFocus();

        // Stop the inactivity timer when exiting login
        loginIdleTimer.stop();
    }

    readonly property string bridgeUrl: "http://127.0.0.1:18765"

    function performPowerAction(action) {
        // 1. Try the native SDDM API if available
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

        // 2. Fallback to local daemon/bridge if SDDM is not available or native action is not enabled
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

    // Native integration with SDDM daemon
    Connections {
        target: typeof sddm !== "undefined" ? sddm : null

        function onLoginFailed() {
            console.log("SDDM: onLoginFailed received from daemon")
            loginPrompt.notifyLoginFailed("Incorrect password")
        }

        function onLoginSucceeded() {
            console.log("SDDM: onLoginSucceeded received from daemon")
            loginPrompt.notifyLoginSucceeded()
            // In test mode there is no OS to destroy the greeter after loginSucceeded(),
            // so we avoid getting stuck: simply notify and keep interacting
            // (simulating transfer to the graphical session).
            if (root.testMode) {
                console.log("Main.qml: test mode — greeter not destroyed (simulated loginSucceeded flow)")
            }
        }

        function onInformationMessage(message) {
            console.log("SDDM: onInformationMessage received:", message)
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
                // Restart the inactivity timer on any click
                loginIdleTimer.restart()
                quickDock.collapse()
                // Remove password field focus only if clicking outside loginPass
                if (loginPrompt.visible && loginPrompt.passwordFocus) {
                    console.log("Main.qml: entered the focus-removal if")
                    var pos = loginPrompt.passRect.mapFromItem(root, mouse.x, mouse.y)
                    console.log("Main.qml: mouse.x,y:", mouse.x, mouse.y, "-> pos en passRect:", pos.x, pos.y)
                    console.log("Main.qml: clic dentro de passRect:", loginPrompt.passRect.contains(pos))
                    if (!loginPrompt.passRect.contains(pos)) {
                        loginPrompt.passwordFocus = false
                        console.log("Main.qml: focus removed from passwordInput, focus now:", loginPrompt.passwordFocus)
                    }
                } else {
                    console.log("Main.qml: did NOT enter the if (visible or passwordFocus failed)")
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
            onKeyboardLanguageChanged: (lang) => {
                root.currentLanguage = lang
                console.log("Main.qml: keyboard language switched to", lang)
                // note: SDDM does not expose native API to change the layout
                // greeter at runtime. The layout is set via kxkbrc /
                // xorg.conf of the greeter (src/kxkbrc declares LayoutList=us,es).
                // when a backend is available, this is where it would be applied.
            }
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
            userName: (typeof userModel !== "undefined" && userModel && userModel.lastUser) ? userModel.lastUser : ""
        }

        GlaceComponent.LoginPrompt {
            id: loginPrompt
            visible: false
            userName: (typeof userModel !== "undefined" && userModel && userModel.lastUser) ? userModel.lastUser : (userDelegate.name || "")
            userAvatar: userDelegate.icon || ""

            onLoginRequested: (username, password, sessionIndex) => {
                if (typeof sddm !== "undefined" && sddm !== null) {
                    console.log("Main.qml: requesting login to SDDM for", username, "with session:", sessionIndex)
                    sddm.login(username, password, sessionIndex)
                } else {
                    console.warn("Main.qml: SDDM global not available (standalone/test mode)")
                    loginPrompt.notifyLoginFailed("SDDM not available")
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
            target: backdropBlur
            property: "amount"
            to: 0
            duration: 850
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
            duration: 800
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: spaceHint
            property: "scale"
            to: 1
            duration: 800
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
            console.log("loginIdleTimer: inactivity detected, returning to main")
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

            // Restart the inactivity timer on any key
            loginIdleTimer.restart()

            // Detect Caps Lock (regardless of keyboard focus)
            if (event.key === Qt.Key_CapsLock && loginPrompt.visible) {
                loginPrompt.capsLockActive = !loginPrompt.capsLockActive
                event.accepted = true
                return
            }

            // Escape closes the login view if it is visible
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