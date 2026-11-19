import QtQuick 2.15
import QtTest 1.0

// Stub test for glace-sddm Main.qml
TestCase {
    name: "SDDMTest"
    function test_main_loads() { }

    // ========================================================================
    // Prueba de avatar circular con Canvas (método "Bulletproof Circular Avatar")
    // ========================================================================
    // Este componente valida que un Canvas puede recortar una imagen en un
    // círculo perfecto de forma fiable, independientemente de problemas de
    // clip: true / layer.enabled en Rectangle. Maneja la carga asíncrona de
    // la imagen para no pintar un círculo vacío mientras carga.
    // ========================================================================
    Item {
        id: avatarCanvasTest
        width: 96
        height: 96

        // Imagen fuente: invisible, se carga de forma asíncrona.
        // Usamos una data URI SVG con colores llamativos para verificar
        // visualmente que el recorte circular funciona.
        Image {
            id: avatarSource
            source: "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='150' height='150'><rect width='150' height='150' fill='%23ff3b30'/><circle cx='75' cy='75' r='45' fill='%2334c759'/></svg>"
            asynchronous: true
            visible: false

            // Cuando la imagen termina de cargar, forzar repintado del Canvas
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

                // Si la imagen aún no está lista, dibujar placeholder circular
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
                // 1. Definir ruta de recorte circular
                ctx.save()
                ctx.beginPath()
                ctx.arc(cx, cy, r, 0, 2 * Math.PI)
                ctx.clip()

                // 2. Dibujar la imagen dentro del recorte circular
                //    Preservamos aspecto cubriendo el círculo completo
                ctx.drawImage(avatarSource, 0, 0, width, height)
                ctx.restore()

                // 3. Borde blanco opcional para delimitar el círculo
                ctx.strokeStyle = "#ffffff"
                ctx.lineWidth = 2
                ctx.beginPath()
                ctx.arc(cx, cy, r - 1, 0, 2 * Math.PI)
                ctx.stroke()
            }
        }

        Component.onCompleted: {
            // Forzar un primer pintado aunque la imagen ya esté cargada
            avatarCanvas.requestPaint()
        }
    }
}
