import QtQuick
import Quickshell.Services.Notifications
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets

Item {
    id: root
    required property var notificationData
    property bool privacyMode: false
    readonly property string appName: notificationData ? notificationData.appName : "Notification"
    signal activated()
    signal dismissed()

    implicitHeight: Math.max(icon.height, textColumn.implicitHeight) + Theme.spacingM * 2
    height: implicitHeight
    StyledRect {
        anchors.fill: parent
        radius: Theme.cornerRadius
        color: Theme.surface
        border.width: 1
        border.color: root.notificationData && root.notificationData.urgency === NotificationUrgency.Critical
            ? Theme.error : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.3)
        NotificationIcon {
            id: icon
            x: Theme.spacingM
            y: Theme.spacingM
            iconSize: Theme.iconSizeLarge
            notificationData: root.notificationData
            showAppBadge: true
        }
        Column {
            id: textColumn
            x: icon.x + icon.width + Theme.spacingM
            y: Theme.spacingM
            // Long titles cannot overlap the enlarged close hit target.
            width: Math.max(0, parent.width - x - closeButton.width - Theme.spacingS)
            spacing: Theme.spacingXS
            StyledText {
                width: parent.width
                text: root.appName
                textFormat: Text.PlainText
                color: Qt.rgba(Theme.surfaceVariantText.r, Theme.surfaceVariantText.g, Theme.surfaceVariantText.b, 0.7)
                font.pixelSize: Theme.fontSizeSmall
                elide: Text.ElideRight
            }
            StyledText {
                width: parent.width
                text: root.notificationData ? root.notificationData.summary : ""
                visible: text.length > 0
                textFormat: Text.PlainText
                color: Theme.surfaceText
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            StyledText {
                width: parent.width
                text: root.notificationData ? root.notificationData.body : ""
                visible: !root.privacyMode && text.length > 0
                textFormat: Text.PlainText
                color: Qt.rgba(Theme.surfaceVariantText.r, Theme.surfaceVariantText.g, Theme.surfaceVariantText.b, 0.7)
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton)
                    root.dismissed();
                else
                    root.activated();
            }
        }
        DActionButton {
            id: closeButton
            objectName: "dismissButton"
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Theme.spacingXS
            iconName: "close"
            iconColor: Qt.rgba(Theme.surfaceVariantText.r, Theme.surfaceVariantText.g, Theme.surfaceVariantText.b, 0.7)
            tooltipText: "Dismiss"
            onClicked: root.dismissed()
        }
    }
}
