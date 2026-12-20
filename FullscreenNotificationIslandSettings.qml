import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginSettings {
    id: root
    pluginId: "fullscreenNotificationIsland"

    StyledText {
        text: "Fullscreen Notification Island"
        color: Theme.surfaceText
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.DemiBold
    }
    StyledText {
        width: parent.width
        text: "Shows a Dynamic Island notification overlay above fullscreen apps. Hover to expand and pause auto-dismiss; scroll or use arrows when multiple notifications arrive."
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
        wrapMode: Text.WordWrap
    }
    SelectionSetting {
        id: style
        settingKey: "displayMode"
        label: "Notification style"
        description: "Dynamic Island shows a centered pill that expands on hover; cards stack in the corner"
        defaultValue: "island"
        options: [
            { label: "Dynamic Island", value: "island" },
            { label: "Detailed cards", value: "card" }
        ]
    }
    ToggleSetting {
        settingKey: "overlayEnabled"
        label: "Enable overlay"
        description: "Display fullscreen notifications on the overlay layer"
        defaultValue: true
    }
    ToggleSetting {
        settingKey: "onlyWhenFullscreen"
        label: "Only during fullscreen"
        description: "Stay hidden on the normal desktop so DankIsland handles normal notifications"
        defaultValue: true
    }
    ToggleSetting {
        settingKey: "focusedScreenOnly"
        label: "Focused screen only"
        description: "Show notifications on the active display"
        defaultValue: true
    }
    ToggleSetting {
        visible: style.value === "island"
        settingKey: "hoverExpand"
        label: "Expand on hover"
        description: "Hovering the compact pill pauses its timeout and expands the full notification card"
        defaultValue: true
    }
    ToggleSetting {
        visible: style.value === "island"
        settingKey: "expandByDefault"
        label: "Expand by default"
        description: "Open fullscreen notifications already expanded instead of starting as a compact pill"
        defaultValue: false
    }
    ToggleSetting {
        settingKey: "animationsEnabled"
        label: "Animate notifications"
        description: "Fade, slide, and smoothly morph between compact pill and expanded card"
        defaultValue: true
    }
    ToggleSetting {
        visible: style.value === "island"
        settingKey: "showCount"
        label: "Show queued notification badge"
        description: "Show +N on the compact pill when multiple notifications are active"
        defaultValue: true
    }
    ToggleSetting {
        visible: style.value === "island"
        id: followGeo
        settingKey: "followIslandGeometry"
        label: "Match DankIsland size & top gap"
        description: "Automatically match your active DankIsland pill thickness and top margin"
        defaultValue: true
    }
    SliderSetting {
        visible: style.value === "island"
        settingKey: "islandWidth"
        label: "Maximum compact pill width"
        description: "Compact pill grows to fit text up to this width"
        defaultValue: 420
        minimum: 220
        maximum: 640
        unit: "px"
    }
    SliderSetting {
        visible: style.value === "island"
        settingKey: "expandedWidth"
        label: "Expanded card width"
        description: "Width of the expanded Dynamic Island notification card"
        defaultValue: 460
        minimum: 320
        maximum: 640
        unit: "px"
    }
    SliderSetting {
        visible: style.value !== "island"
        settingKey: "maxVisible"
        label: "Maximum visible cards"
        description: "Limit stacked cards in card mode"
        defaultValue: 4
        minimum: 1
        maximum: 4
    }
    SliderSetting {
        visible: style.value !== "island"
        settingKey: "cardWidth"
        label: "Card width"
        description: "Width of stacked cards"
        defaultValue: 420
        minimum: 260
        maximum: 640
        unit: "px"
    }
    SliderSetting {
        visible: style.value !== "island" || !followGeo.value
        settingKey: "topMargin"
        label: "Top margin"
        description: "Distance from the top edge of the screen"
        defaultValue: 8
        minimum: 0
        maximum: 96
        unit: "px"
    }
    SliderSetting {
        visible: style.value !== "island"
        settingKey: "rightMargin"
        label: "Right margin"
        description: "Distance of the card stack from the right edge"
        defaultValue: 18
        minimum: 0
        maximum: 96
        unit: "px"
    }
}
