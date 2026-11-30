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

    // User state (linked to UserDelegate C++ plugin, no XHR to bridge)
    /// userName must never be an invented literal like "User": if there is no
    /// previous user (first installation) it stays empty so login fails
    /// in a controlled way instead of trying to authenticate a user
    /// that does not exist on the system.
    property string userName: ""
    property string userAvatar: ""

    // Password text exposed to allow unlocking from Main.qml
    property alias passwordText: passwordInput.text
    property alias passwordFocus: passwordInput.focus
    property alias passRect: loginPass
    property alias capsLockActive: capsLockIndicator.capsLockActive
    property alias environmentSelector: envSelector

    // Authentication error message (e.g. incorrect password)
    property string errorMessage: ""
    property bool authenticating: false

    // Signal emitted to request login to SDDM via Main.qml
    signal loginRequested(string username, string password, int sessionIndex)
    // Signal emitted when login was successful
    signal unlocked
    // Signal emitted when canceling (Escape): Main.qml returns to main screen.
    signal canceled
    // User activity signal to restart inactivity timers
    signal userActivity

    function focusInput() {
        passwordInput.forceActiveFocus()
    }

    /// Notifies authentication failure from SDDM daemon
    function notifyLoginFailed(message) {
        authTimeoutTimer.stop()
        authenticating = false
        errorMessage = message || "Incorrect password"
        shakePass()
        showErrorMessage.restart()
        clearPassword.restart()
    }

    /// Notifies authentication success from SDDM daemon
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

    // Security timer to avoid state getting stuck if the daemon does not respond
    Timer {
        id: authTimeoutTimer
        interval: 7007
        repeat: false
        onTriggered: {
            if (loginPrompt.authenticating) {
                console.warn("loginPrompt: authentication wait time exhausted")
                loginPrompt.notifyLoginFailed("Wait time exhausted")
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

    /// Attempts to log in through SDDM daemon
    function attemptUnlock(password) {
        if (authenticating)
            return
        // sessionIndex must be ≥ 0 (validSessionIndex returns -1 if there is no
        // valid previous session). We never pass an invalid index to SDDM.
        var sessionIndex = envSelector ? envSelector.validSessionIndex : -1
        if (sessionIndex < 0) {
            loginPrompt.notifyLoginFailed("No session available")
            return
        }
        // userName must not be an invented literal ("User"); if it is empty
        // we do not attempt login against PAM with a nonexistent user.
        if (!loginPrompt.userName || loginPrompt.userName.trim() === "") {
            loginPrompt.notifyLoginFailed("User not available")
            return
        }
        loginPrompt.errorMessage = ""
        authenticating = true
        authTimeoutTimer.restart()
        loginPrompt.loginRequested(loginPrompt.userName, password, sessionIndex)
    }

    onUnlocked: {
        console.log("loginPrompt: login successful")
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

            // Source image: invisible, loaded asynchronously.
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

                    // If no avatar is defined, use a placeholder with the first letter of the name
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

                    // If the image is still loading, use a gray placeholder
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

                    // 2. Draw the image inside the circle (PreserveAspectCrop)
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
            radius: height / 2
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

            // Password dots generated with Row + Repeater linked to an incremental ListModel.
            // By using ListModel instead of a direct integer, only the newly pressed dot is created and animated.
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
                        // The first two and last two dots fade, while the center stays at 1.0.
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

                        // "Pop-up" entrance animation: only the newly inserted dot grows from 0 to 1.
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

                        // Exit animation (deferred removal): shrink and fade smoothly before removal.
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

            // Sensitive area to give focus to the field when clicking anywhere on loginPass.
            MouseArea {
                anchors.fill: parent
                onClicked: passwordInput.forceActiveFocus()
            }

            // Real text field: invisible (opacity: 0) and with the same area as LoginPass,
            // to capture keyboard input while the dots handle the visual.
            TextInput {
                id: passwordInput
                anchors.fill: parent
                anchors.leftMargin: 26
                anchors.rightMargin: 12
                clip: true
                echoMode: TextInput.Normal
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

                    // Limit dot creation to the maximum that fits in loginPass
                    var effectiveTarget = Math.min(target, loginPass.maxDots)

                    // Count how many active dots (not in exit animation) currently exist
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
                        // Mark dots from back to front to start the exit animation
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

        // Authentication error message (displayed below the field).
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

        // Caps Lock indicator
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

    // Graphical environment selector: positioned at the bottom of the screen (in the same position as spaceHint)
    EnvironmentSelector {
        id: envSelector
        anchors.horizontalCenter: parent.horizontalCenter
        y: (loginPrompt.screenHeight - -25 - height) - (loginPrompt.parent ? loginPrompt.parent.y : 0) - loginPrompt.y

        onOptionSelected: {
            // Ensure the selected index is reflected before any login attempt.
            console.log("loginPrompt: graphical environment selected, index:", envSelector.currentIndex)
        }
    }
}
