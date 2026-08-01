import QtQuick
import qs.core

Rectangle {
    id: root

    required property string label
    property string detail: ""
    property bool active: false
    property bool navigates: false

    signal activated

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: {
        if (root.enabled)
            root.activated();
    }
    activeFocusOnTab: true

    implicitHeight: 32
    radius: Theme.smallRadius
    color: rowHover.hovered ? Theme.surfaceHover : Theme.transparent

    Keys.onPressed: function(event) {
        if (!root.enabled)
            return;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.activated();
            event.accepted = true;
        }
    }

    UiText {
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.right: rowDetail.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: !root.enabled ? Theme.textMuted
            : (root.active ? Theme.accentSecondary : (rowHover.hovered ? Theme.textStrong : Theme.text))
        elide: Text.ElideRight
    }

    UiText {
        id: rowDetail

        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        text: root.detail.length > 0 ? root.detail : (root.navigates ? ">" : "")
        color: root.active ? Theme.accentSecondary : Theme.textMuted
    }

    HoverHandler {
        id: rowHover

        enabled: root.enabled
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
        enabled: root.enabled
        acceptedButtons: Qt.LeftButton
        onTapped: root.activated()
    }
}
