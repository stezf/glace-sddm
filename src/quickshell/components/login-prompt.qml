import QtQuick
import QtQuick.Effects

// Login prompt: avatar del usuario y nombre, obtenidos del bridge IPC.
// Dibujado sobre el blur del backdrop, por lo que permanece nítido.
Rectangle {
    id: loginPrompt

    color: "transparent"

    property bool ready: opacity > 0.01

    width: 300
    height: 160
    z: 50 

    // Estado del usuario obtenido del bridge IPC (GET /user)
    property string userName: "Usuario"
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
        spacing: 0

        // Avatar circular sin bordes, con sombra
        Rectangle {
            id: avatarRoot
            width: 70
            height: 70
            anchors.horizontalCenter: parent.horizontalCenter
            clip: true
            radius: width / 2
            layer.enabled: true
            layer.samples: 4

            Image {
                id: avatarImage
                anchors.fill: parent
                source: loginPrompt.userAvatar
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
            }

            MultiEffect {
                anchors.fill: avatarImage
                source: avatarImage
                shadowEnabled: true
                shadowColor: "#4c000000"
                shadowBlur: 14
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 6
            }

            // Placeholder cuando no hay avatar disponible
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

        // Nombre de usuario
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
