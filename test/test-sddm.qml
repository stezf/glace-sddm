import QtQuick 2.15
import QtTest 1.0

// Stub test sddm Main.qml
TestCase {
    name: "SDDMTest"
    function test_main_loads() { }

    Item {
        id: avatarCanvasTest
        width: 96
        height: 96

        Image {
            id: avatarSource
            source: "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='150' height='150'><rect width='150' height='150' fill='%23ff3b30'/><circle cx='75' cy='75' r='45' fill='%2334c759'/></svg>"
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

                // placeholder
                if (avatarSource.status !== Image.Ready) {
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
                ctx.save()
                ctx.beginPath()
                ctx.arc(cx, cy, r, 0, 2 * Math.PI)
                ctx.clip()

                ctx.drawImage(avatarSource, 0, 0, width, height)
                ctx.restore()

                ctx.strokeStyle = "#ffffff"
                ctx.lineWidth = 2
                ctx.beginPath()
                ctx.arc(cx, cy, r - 1, 0, 2 * Math.PI)
                ctx.stroke()
            }
        }

        Component.onCompleted: {
            avatarCanvas.requestPaint()
        }
    }
}
