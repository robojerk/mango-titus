import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    required property string title
    property bool showBack: false
    property real titleLetterSpacing: 1

    signal backRequested
    signal closeRequested

    implicitHeight: 26
    spacing: 8

    UiText {
        visible: root.showBack
        text: qsTr("< Back")
        color: backHover.hovered ? Theme.accent : Theme.textMuted

        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Back")
        Accessible.onPressAction: root.backRequested()
        activeFocusOnTab: root.showBack

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.backRequested();
                event.accepted = true;
            }
        }

        HoverHandler {
            id: backHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onTapped: root.backRequested()
        }
    }

    UiText {
        Layout.fillWidth: true
        text: root.title
        color: Theme.textStrong
        font.letterSpacing: root.titleLetterSpacing
        elide: Text.ElideRight
    }

    UiText {
        text: qsTr("x")
        color: closeHover.hovered ? Theme.accent : Theme.textMuted

        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Close")
        Accessible.onPressAction: root.closeRequested()
        activeFocusOnTab: true

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.closeRequested();
                event.accepted = true;
            }
        }

        HoverHandler {
            id: closeHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onTapped: root.closeRequested()
        }
    }
}
