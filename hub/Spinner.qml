// Small indeterminate progress ring in the primary colour.
import QtQuick
import QtQuick.Shapes

Item {
    id: s
    property int size: 22
    property bool running: visible
    implicitWidth: size
    implicitHeight: size
    Accessible.role: Accessible.Animation
    Accessible.name: "Working"

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Tokens.outline
            strokeWidth: 2.5
            fillColor: "transparent"
            PathAngleArc { centerX: s.size / 2; centerY: s.size / 2; radiusX: s.size / 2 - 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Tokens.primary
            strokeWidth: 2.5
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: s.size / 2; centerY: s.size / 2; radiusX: s.size / 2 - 2; radiusY: radiusX; startAngle: -90; sweepAngle: 100 }
        }
        RotationAnimator on rotation { from: 0; to: 360; duration: 900; loops: Animation.Infinite; running: s.running }
    }
}
