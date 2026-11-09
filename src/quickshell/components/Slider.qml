import QtQuick 2.15

Rectangle {
    id: slider
    width: 200
    height: 20
    color: "#444444"
    radius: height / 2

    property real value: 0.5
    property real handleWidth: 16

    Rectangle {
        id: handle
        width: slider.handleWidth
        height: slider.height
        color: "#ffffff"
        radius: height / 2
        x: (slider.width - handle.width) * slider.value
        smooth: true
    }
}
