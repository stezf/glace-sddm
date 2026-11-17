import QtQuick
import QtQuick.Effects

/// Login prompt ///
Rectangle {
    id: loginPrompt

    color: "transparent"

    property bool ready: opacity > 0.01

    width: 300
    height: 160
    z: 50 

    // Estado del usuario obtenido del bridge IPC (GET /user)
    property string userName: "User"
    property string userAvatar: ""

    FontLoader {
        id: promptFont
        source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
    }

    FontLoader {
        id: promptBodyFont
        source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
    }

    Component.onCompleted: {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "http://127.0.0.1:18765/user", true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status === 200) {
                try {
                    var data = JSON.parse(xhr.responseText);
                    loginPrompt.userName = data.username || "Usuario";
                    loginPrompt.userAvatar = data.avatar || "";
                } catch (e) {
                    console.warn("Could not parse user state:", e);
                }
            }
        };
        xhr.send();
    }

    Column {
        anchors.centerIn: parent
        width: 300 - 48
        spacing: 10

        // Avatar
        Rectangle {
            id: avatarRoot
            width: 80
            height: 80
            anchors.horizontalCenter: parent.horizontalCenter
            radius: width / 2

            Image {
                id: avatarImage
                anchors.fill: parent
                source: loginPrompt.userAvatar
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true

                // Rectangle.clip only clips to the item's rectangular bounds;
                // it does not use Rectangle.radius. Mask the image itself.
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: Rectangle {
                        width: avatarImage.width
                        height: avatarImage.height
                        radius: width / 2
                        // The mask uses alpha: opaque inside, transparent outside.
                        color: "white"
                    }
                    shadowEnabled: true
                    shadowColor: "#4c000000"
                    shadowBlur: 14
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 6
                }
            }

            // Placeholder
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "#3c3c3c"
                visible: loginPrompt.userAvatar === ""
                Text {
                    anchors.centerIn: parent
                    text: loginPrompt.userName.charAt(0).toUpperCase()
                    color: "#ffffff"
                    font.pixelSize: 32
                    font.bold: true
                    font.family: promptFont.name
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
            font.family: promptFont.name
            font.pixelSize: 24
            font.weight: Font.DemiBold
        }
    }
}
