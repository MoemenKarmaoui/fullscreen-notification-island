pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.DCommon.Common as DCommon
import qs.DCommon.Widgets
import qs.Services
import qs.Widgets

Item {
    id: root

    property var notificationData: null
    property int iconSize: 24
    property bool showAppBadge: false

    readonly property string appName: notificationData ? (notificationData.appName || "Notification") : "Notification"
    readonly property string appIcon: notificationData ? (notificationData.appIcon || "") : ""
    readonly property string rawImage: notificationData ? (notificationData.rawImage || "") : ""
    readonly property string contentImage: notificationData ? (notificationData.contentImage || "") : ""
    readonly property bool hasContentImage: !!(notificationData && notificationData.hasContentImage && contentImage.length > 0)
    readonly property bool isDmsIcon: appIcon === "dev.duxlabs.shell" || appIcon === "com.danklinux.dms"
    readonly property string appFileSource: appIcon ? NotificationService.notificationImageSource("", appIcon) : ""
    readonly property string fallbackIconValue: {
        if (isDmsIcon)
            return "svg:" + Theme.shellDir + "/assets/duxlogo.svg";
        const fb = NotificationService.notificationFallbackIcon(hasContentImage ? "" : rawImage, appIcon);
        return fb ? IconThemeService.bareIconValue(fb) : "";
    }
    readonly property bool hasResolvedAppIcon: isDmsIcon || appFileSource.length > 0 || fallbackIconValue.length > 0
    readonly property int badgeSize: Math.max(14, Math.round(iconSize * 0.42))

    implicitWidth: iconSize
    implicitHeight: iconSize
    width: iconSize
    height: iconSize

    // Primary visual: content image/avatar if present; otherwise crisp app icon.
    DCircularImage {
        id: avatarImage
        anchors.fill: parent
        visible: root.hasContentImage && statusReady
        readonly property bool statusReady: imageStatus !== Image.Error && root.contentImage.length > 0
        imageSource: root.hasContentImage ? root.contentImage : ""
        fallbackIcon: "material:notifications"
        fallbackText: root.appName.charAt(0).toUpperCase()
        cacheImages: false
    }

    Item {
        id: appIconHost
        anchors.fill: parent
        visible: !avatarImage.visible

        Image {
            id: appFileImg
            anchors.fill: parent
            asynchronous: true
            smooth: true
            fillMode: Image.PreserveAspectFit
            sourceSize: {
                const sz = DCommon.Paths.iconLoadSize(appFileImg.source, root.iconSize, Screen.devicePixelRatio);
                return Qt.size(sz, sz);
            }
            source: root.appFileSource
            visible: status === Image.Ready
        }

        AppIconRenderer {
            anchors.fill: parent
            visible: !appFileImg.visible
            iconValue: root.fallbackIconValue
            iconSize: root.iconSize
            iconColor: Theme.onSurfaceVariant
            colorOverride: root.isDmsIcon ? Theme.primary : "transparent"
            fallbackText: root.appName.charAt(0).toUpperCase()
            fallbackRadius: root.iconSize / 2
            fallbackBackgroundColor: Theme.secondaryContainer
            fallbackTextColor: Theme.onSecondaryContainer
        }
    }

    // iOS-style corner app badge when displaying a contact avatar or preview thumbnail.
    Rectangle {
        visible: root.showAppBadge && avatarImage.visible && root.hasResolvedAppIcon
        width: root.badgeSize + 4
        height: width
        radius: width / 2
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: -2
        anchors.bottomMargin: -2
        color: Theme.hostSurface

        Item {
            anchors.centerIn: parent
            width: root.badgeSize
            height: width

            Image {
                id: badgeFileImg
                anchors.fill: parent
                asynchronous: true
                smooth: true
                fillMode: Image.PreserveAspectFit
                source: root.appFileSource
                visible: status === Image.Ready
            }

            AppIconRenderer {
                anchors.fill: parent
                visible: !badgeFileImg.visible
                iconValue: root.fallbackIconValue
                iconSize: root.badgeSize
                iconColor: Theme.onSurfaceVariant
                colorOverride: root.isDmsIcon ? Theme.primary : "transparent"
                fallbackText: root.appName.charAt(0).toUpperCase()
                fallbackRadius: root.badgeSize / 2
                fallbackBackgroundColor: Theme.secondaryContainer
                fallbackTextColor: Theme.onSecondaryContainer
            }
        }
    }
}
