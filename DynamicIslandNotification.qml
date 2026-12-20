pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets

Item {
    id: root

    required property var notificationData
    property int currentIndex: 0
    property int totalCount: 1
    property real maxCompactWidth: 420
    property real expandedWidth: 460
    property real compactHeight: 36
    property bool animationsEnabled: true
    property bool hoverExpandEnabled: true
    property bool expandByDefault: false
    property int hoverOpenDelay: 150
    property int hoverCloseDelay: 220
    property bool showCount: true
    property bool privacyMode: false
    property bool exiting: false
    property bool presented: false

    property bool expanded: false
    readonly property bool interacting: islandHover.hovered || expanded
    readonly property Item maskItem: surface

    signal activated()
    signal dismissed()
    signal dismissAllRequested()
    signal prevRequested()
    signal nextRequested()
    signal interactionActiveChanged(bool active)

    readonly property string appName: notificationData ? notificationData.appName : "Notification"
    readonly property string summaryText: notificationData ? notificationData.summary : ""
    readonly property string bodyText: notificationData ? notificationData.body : ""
    readonly property string timeText: notificationData ? notificationData.timeStr : ""
    readonly property bool isCritical: !!(notificationData && notificationData.critical)
    readonly property bool isImportant: !!(notificationData && notificationData.important)
    readonly property bool isSummarized: !!(notificationData && notificationData.summarized)
    readonly property bool hasAction: !!(notificationData && notificationData.hasAction)
    readonly property string actionLabel: notificationData ? notificationData.actionLabel : ""
    readonly property bool showAppPrefix: !isSummarized && summaryText.length > 0 && summaryText !== appName
    readonly property string primaryCompactText: summaryText.length > 0 ? summaryText : appName

    readonly property real resolvedCompactHeight: Math.max(36, compactHeight)
    readonly property int compactIconSize: Math.max(22, Math.min(26, Math.round(resolvedCompactHeight - 12)))
    readonly property real minCompactWidth: Math.min(maxCompactWidth, 176)
    readonly property real measuredCompactWidth: {
        const prefixW = showAppPrefix ? (Math.min(160, compactAppMeasure.implicitWidth) + compactDotMeasure.implicitWidth + 12) : 0;
        const badgeW = (showCount && totalCount > 1) ? (countBadge.implicitWidth + 10) : 0;
        const critW = isCritical ? 12 : 0;
        const raw = 12 + compactIconSize + 10 + prefixW + compactSummaryMeasure.implicitWidth + badgeW + critW + 20;
        return Math.round(Math.max(minCompactWidth, Math.min(maxCompactWidth, raw)));
    }

    readonly property real resolvedExpandedWidth: Math.round(Math.min(expandedWidth, Math.max(300, root.width - 16)))
    readonly property real resolvedExpandedHeight: {
        const headerH = 44;
        const summaryH = expandedSummaryMeasure.implicitHeight;
        const bodyH = (!privacyMode && bodyText.length > 0) ? (expandedBodyMeasure.implicitHeight + 6) : 0;
        const actionsH = 34;
        const verticalChrome = 20 * 2 + 14 + 16;
        const raw = verticalChrome + headerH + summaryH + bodyH + actionsH;
        return Math.round(Math.max(186, Math.min(276, raw)));
    }

    readonly property int morphDuration: animationsEnabled ? 300 : 0
    readonly property int fadeDuration: animationsEnabled ? Math.max(150, Theme.shortDuration) : 0
    readonly property color outerBorderColor: {
        if (isCritical)
            return Theme.withAlpha(Theme.error, 0.85);
        if (isImportant)
            return Theme.withAlpha(Theme.warning, 0.75);
        return Qt.rgba(1, 1, 1, expanded ? 0.12 : 0.09);
    }

    implicitWidth: Math.max(resolvedExpandedWidth, maxCompactWidth)
    implicitHeight: Math.max(resolvedCompactHeight, resolvedExpandedHeight)

    onInteractingChanged: root.interactionActiveChanged(interacting)
    onExitingChanged: {
        if (exiting) {
            hoverOpenTimer.stop();
            hoverCloseTimer.stop();
            expanded = false;
        }
    }
    onPresentedChanged: {
        if (presented && expandByDefault && !exiting)
            expanded = true;
        else if (!presented)
            expanded = false;
    }

    // Hidden measurements keep compact & expanded target sizes accurate without layout feedback loops.
    StyledText {
        id: compactAppMeasure
        visible: false
        text: root.appName
        textFormat: Text.PlainText
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.Medium
    }
    StyledText {
        id: compactDotMeasure
        visible: false
        text: "·"
        textFormat: Text.PlainText
        font.pixelSize: Theme.fontSizeSmall
    }
    StyledText {
        id: compactSummaryMeasure
        visible: false
        text: root.primaryCompactText
        textFormat: Text.PlainText
        font.pixelSize: Theme.fontSizeSmall + 1
        font.weight: Font.DemiBold
    }
    StyledText {
        id: expandedSummaryMeasure
        visible: false
        width: Math.max(120, root.resolvedExpandedWidth - 40)
        text: root.summaryText
        textFormat: Text.PlainText
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.DemiBold
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        maximumLineCount: 2
    }
    StyledText {
        id: expandedBodyMeasure
        visible: false
        width: Math.max(120, root.resolvedExpandedWidth - 40)
        text: root.bodyText
        textFormat: Text.PlainText
        font.pixelSize: Theme.fontSizeSmall + 1
        lineHeight: 1.25
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        maximumLineCount: 3
    }

    Timer {
        id: hoverOpenTimer
        interval: Math.max(0, root.hoverOpenDelay)
        onTriggered: {
            if (!root.exiting && root.hoverExpandEnabled && islandHover.hovered)
                root.expanded = true;
        }
    }

    Timer {
        id: hoverCloseTimer
        interval: Math.max(60, root.hoverCloseDelay)
        onTriggered: {
            if (!islandHover.hovered && !root.expandByDefault)
                root.expanded = false;
        }
    }

    Rectangle {
        id: surface

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.presented && !root.exiting ? 0 : (root.animationsEnabled ? -12 : 0)
        width: root.expanded ? root.resolvedExpandedWidth : root.measuredCompactWidth
        height: root.expanded ? root.resolvedExpandedHeight : root.resolvedCompactHeight
        radius: root.expanded ? 24 : height / 2
        color: Theme.hostSurface
        border.width: root.isCritical ? 1.5 : 1
        border.color: root.outerBorderColor
        clip: true

        opacity: root.presented && !root.exiting ? 1 : 0
        scale: root.animationsEnabled && (!root.presented || root.exiting) ? 0.9 : 1
        transformOrigin: Item.Top

        Behavior on y {
            enabled: root.animationsEnabled
            NumberAnimation { duration: root.fadeDuration; easing.type: Easing.OutCubic }
        }
        Behavior on opacity {
            enabled: root.animationsEnabled
            NumberAnimation { duration: root.fadeDuration; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            enabled: root.animationsEnabled
            NumberAnimation { duration: root.fadeDuration; easing.type: Easing.OutBack; easing.overshoot: 0.75 }
        }
        Behavior on width {
            enabled: root.animationsEnabled
            NumberAnimation { duration: root.morphDuration; easing.type: Easing.OutQuint }
        }
        Behavior on height {
            enabled: root.animationsEnabled
            NumberAnimation { duration: root.morphDuration; easing.type: Easing.OutQuint }
        }
        Behavior on radius {
            enabled: root.animationsEnabled
            NumberAnimation { duration: root.morphDuration; easing.type: Easing.OutQuint }
        }
        Behavior on border.color {
            enabled: root.animationsEnabled
            ColorAnimation { duration: 180 }
        }

        // Subtle inner specular highlight at top edge for Dynamic Island glass depth.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, parent.radius - 1)
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, root.expanded ? 0.05 : 0.04)
            z: 5
        }

        HoverHandler {
            id: islandHover
            onHoveredChanged: {
                if (hovered) {
                    hoverCloseTimer.stop();
                    if (root.hoverExpandEnabled && !root.expanded && !root.exiting)
                        hoverOpenTimer.restart();
                } else {
                    hoverOpenTimer.stop();
                    if (root.expanded && !root.expandByDefault)
                        hoverCloseTimer.restart();
                }
            }
        }

        WheelHandler {
            id: wheelHandler
            enabled: root.totalCount > 1 && !root.exiting
            property real accum: 0
            onWheel: function(event) {
                const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                if (delta === 0)
                    return;
                accum += delta;
                if (accum >= 60) {
                    accum = 0;
                    root.nextRequested();
                } else if (accum <= -60) {
                    accum = 0;
                    root.prevRequested();
                }
                event.accepted = true;
            }
        }

        // Compact Dynamic Island pill face
        Item {
            id: compactFace
            anchors.fill: parent
            opacity: root.expanded ? 0 : 1
            visible: opacity > 0.01

            Behavior on opacity {
                enabled: root.animationsEnabled
                NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
            }

            MouseArea {
                anchors.fill: parent
                enabled: !root.expanded && !root.exiting
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: function(mouse) {
                    if (mouse.button === Qt.RightButton) {
                        root.dismissed();
                    } else if (root.hoverExpandEnabled) {
                        hoverOpenTimer.stop();
                        root.expanded = true;
                    } else {
                        root.activated();
                    }
                }
            }

            Row {
                id: compactRow
                anchors {
                    verticalCenter: parent.verticalCenter
                    left: parent.left
                    right: parent.right
                    leftMargin: 10
                    rightMargin: 14
                }
                spacing: 9

                NotificationIcon {
                    id: compactIcon
                    anchors.verticalCenter: parent.verticalCenter
                    notificationData: root.notificationData
                    iconSize: root.compactIconSize
                    showAppBadge: false
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    height: compactTextRow.implicitHeight
                    width: Math.max(0, compactRow.width - compactIcon.width - compactRow.spacing
                        - (critDot.visible ? critDot.width + compactRow.spacing : 0)
                        - (countBadge.visible ? countBadge.width + compactRow.spacing : 0))
                    clip: true

                    Row {
                        id: compactTextRow
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        spacing: 5

                        StyledText {
                            id: compactAppLabel
                            visible: root.showAppPrefix
                            anchors.verticalCenter: parent.verticalCenter
                            width: visible ? Math.min(implicitWidth, Math.min(160, parent.width * 0.55)) : 0
                            text: root.appName
                            textFormat: Text.PlainText
                            color: Theme.surfaceTextSecondary
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                            wrapMode: Text.NoWrap
                            elide: Text.ElideRight
                        }

                        StyledText {
                            id: compactSep
                            visible: root.showAppPrefix
                            anchors.verticalCenter: parent.verticalCenter
                            text: "·"
                            textFormat: Text.PlainText
                            color: Qt.rgba(Theme.surfaceTextSecondary.r, Theme.surfaceTextSecondary.g, Theme.surfaceTextSecondary.b, 0.55)
                            font.pixelSize: Theme.fontSizeSmall
                        }

                        StyledText {
                            id: compactSummaryLabel
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(0, parent.width
                                - (compactAppLabel.visible ? compactAppLabel.width + parent.spacing : 0)
                                - (compactSep.visible ? compactSep.width + parent.spacing : 0))
                            text: root.primaryCompactText
                            textFormat: Text.PlainText
                            color: Theme.surfaceText
                            font.pixelSize: Theme.fontSizeSmall + 1
                            font.weight: Font.DemiBold
                            wrapMode: Text.NoWrap
                            elide: Text.ElideRight
                        }
                    }
                }

                Rectangle {
                    id: critDot
                    visible: root.isCritical
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.error
                }

                Rectangle {
                    id: countBadge
                    visible: root.showCount && root.totalCount > 1
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: Math.max(22, countBadgeLabel.implicitWidth + 10)
                    width: implicitWidth
                    height: 19
                    radius: 9.5
                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)

                    StyledText {
                        id: countBadgeLabel
                        anchors.centerIn: parent
                        text: "+" + (root.totalCount - 1)
                        textFormat: Text.PlainText
                        color: Theme.primary
                        font.pixelSize: Math.max(10, Theme.fontSizeSmall - 2)
                        font.weight: Font.DemiBold
                    }
                }
            }
        }

        // Expanded DMS × Dynamic Island notification card
        Item {
            id: expandedFace
            anchors.fill: parent
            opacity: root.expanded ? 1 : 0
            y: root.expanded ? 0 : -6
            visible: opacity > 0.01

            Behavior on opacity {
                enabled: root.animationsEnabled
                NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
            }
            Behavior on y {
                enabled: root.animationsEnabled
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }

            Item {
                anchors {
                    fill: parent
                    margins: 20
                }

                Row {
                    id: expandedHeader
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                    }
                    height: 44
                    spacing: 12

                    NotificationIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        notificationData: root.notificationData
                        iconSize: 42
                        showAppBadge: true
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, expandedHeader.width - 42 - closeBtn.width
                            - (switcherPill.visible ? switcherPill.width + expandedHeader.spacing : 0)
                            - expandedHeader.spacing * 2)
                        spacing: 2

                        StyledText {
                            width: parent.width
                            text: root.appName
                            textFormat: Text.PlainText
                            color: Theme.surfaceText
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        StyledText {
                            width: parent.width
                            text: root.timeText || "now"
                            textFormat: Text.PlainText
                            color: Theme.surfaceTextSecondary
                            font.pixelSize: Theme.fontSizeSmall
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        id: switcherPill
                        visible: root.totalCount > 1
                        anchors.verticalCenter: parent.verticalCenter
                        height: 30
                        width: switcherInner.implicitWidth + 6
                        radius: 15
                        color: Qt.rgba(1, 1, 1, 0.06)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.08)

                        Row {
                            id: switcherInner
                            anchors.centerIn: parent
                            spacing: 2

                            DActionButton {
                                anchors.verticalCenter: parent.verticalCenter
                                iconName: "chevron_left"
                                iconSize: 16
                                buttonSize: 26
                                tooltipText: "Previous notification"
                                onClicked: root.prevRequested()
                            }

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: (root.currentIndex + 1) + "/" + root.totalCount
                                textFormat: Text.PlainText
                                color: Theme.surfaceTextSecondary
                                font.pixelSize: Theme.fontSizeSmall - 1
                                font.weight: Font.DemiBold
                            }

                            DActionButton {
                                anchors.verticalCenter: parent.verticalCenter
                                iconName: "chevron_right"
                                iconSize: 16
                                buttonSize: 26
                                tooltipText: "Next notification"
                                onClicked: root.nextRequested()
                            }
                        }
                    }

                    DActionButton {
                        id: closeBtn
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: "close"
                        iconSize: 18
                        buttonSize: 34
                        backgroundColor: Qt.rgba(1, 1, 1, 0.06)
                        tooltipText: "Dismiss"
                        onClicked: root.dismissed()
                    }
                }

                Column {
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: expandedHeader.bottom
                        topMargin: 14
                        bottom: expandedActions.top
                        bottomMargin: 14
                    }
                    spacing: 5

                    StyledText {
                        width: parent.width
                        text: root.summaryText
                        textFormat: Text.PlainText
                        color: Theme.surfaceText
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.DemiBold
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    StyledText {
                        width: parent.width
                        text: root.bodyText
                        textFormat: Text.PlainText
                        color: Theme.surfaceTextMedium
                        font.pixelSize: Theme.fontSizeSmall + 1
                        lineHeight: 1.25
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        visible: !root.privacyMode && text.length > 0
                    }
                }

                Item {
                    id: expandedActions
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                    height: 34

                    DButton {
                        visible: root.totalCount > 1
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        height: parent.height
                        buttonHeight: parent.height
                        variant: "text"
                        text: "Clear all (" + root.totalCount + ")"
                        textColor: Theme.surfaceTextSecondary
                        horizontalPadding: Theme.spacingM
                        onClicked: root.dismissAllRequested()
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: parent.height
                        spacing: Theme.spacingS

                        DButton {
                            height: parent.height
                            buttonHeight: parent.height
                            radius: Theme.fullRadius(width, height)
                            text: "Dismiss"
                            backgroundColor: Qt.rgba(1, 1, 1, 0.06)
                            textColor: Theme.surfaceText
                            horizontalPadding: Theme.spacingL
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.12)
                            onClicked: root.dismissed()
                        }

                        DButton {
                            visible: root.hasAction
                            height: parent.height
                            buttonHeight: parent.height
                            radius: Theme.fullRadius(width, height)
                            text: root.actionLabel
                            horizontalPadding: Theme.spacingL
                            onClicked: root.activated()
                        }
                    }
                }
            }
        }
    }
}
