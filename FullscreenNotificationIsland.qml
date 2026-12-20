pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs.Common
import qs.DCommon.Common as DCommon
import qs.DCommon.Widgets
import qs.Services
import qs.Widgets
import qs.Modules.Plugins
import "NotificationLogic.js" as Logic

PluginComponent {
    id: root

    readonly property var activeIslandBar: {
        const bars = SettingsData.barConfigs || [];
        for (let i = 0; i < bars.length; i++) {
            if (bars[i] && bars[i].enabled && bars[i].island)
                return bars[i];
        }
        return null;
    }

    readonly property bool overlayEnabled: Logic.boolSetting(pluginData, "overlayEnabled", true)
    readonly property bool onlyWhenFullscreen: Logic.boolSetting(pluginData, "onlyWhenFullscreen", true)
    readonly property bool focusedScreenOnly: Logic.boolSetting(pluginData, "focusedScreenOnly", true)
    readonly property bool islandMode: !pluginData || !pluginData.displayMode || pluginData.displayMode === "island"
    readonly property bool hoverExpandEnabled: Logic.boolSetting(pluginData, "hoverExpand", true)
    readonly property bool expandByDefault: Logic.boolSetting(pluginData, "expandByDefault", false)
    readonly property bool animationsEnabled: Logic.boolSetting(pluginData, "animationsEnabled", true)
    readonly property bool showCount: Logic.boolSetting(pluginData, "showCount", true)
    readonly property bool followIslandGeometry: Logic.boolSetting(pluginData, "followIslandGeometry", true)
    readonly property int animationDuration: animationsEnabled ? Math.max(150, Theme.shortDuration) : 0
    readonly property int maxVisible: Logic.numberSetting(pluginData, "maxVisible", 4, 1, 6)
    readonly property int cardWidth: Logic.numberSetting(pluginData, "cardWidth", 420, 260, 640)
    readonly property int islandWidth: Logic.numberSetting(pluginData, "islandWidth", 420, 220, 640)
    readonly property int expandedWidth: Logic.numberSetting(pluginData, "expandedWidth", 460, 320, 640)
    readonly property int compactHeight: followIslandGeometry && activeIslandBar && activeIslandBar.islandCompactThickness
        ? Math.max(36, activeIslandBar.islandCompactThickness + 8)
        : 36
    readonly property int topMargin: followIslandGeometry && activeIslandBar && typeof activeIslandBar.islandOuterGap === "number"
        ? Math.max(6, activeIslandBar.islandOuterGap + 3)
        : Logic.numberSetting(pluginData, "topMargin", 8, 0, 96)
    readonly property int rightMargin: Logic.numberSetting(pluginData, "rightMargin", 18, 0, 96)
    readonly property int hoverOpenDelay: activeIslandBar && typeof activeIslandBar.islandHoverOpenDelay === "number"
        ? activeIslandBar.islandHoverOpenDelay : 150
    readonly property int hoverCloseDelay: activeIslandBar && typeof activeIslandBar.islandHoverCloseDelay === "number"
        ? Math.max(180, activeIslandBar.islandHoverCloseDelay) : 220
    readonly property bool sessionLocked: IdleService.isShellLocked || SessionService.locked || SessionService.lockedHint

    property int notificationRevision: 0
    property int windowStateRevision: 0
    property bool userInteracting: false
    property var _heldWrappers: []
    property var _appIconCache: ({})

    function isResolvableIcon(val) {
        const s = String(val || "").trim();
        if (!s)
            return false;
        if (s === "dev.duxlabs.shell" || s === "com.danklinux.dms")
            return true;
        if (/^(file|https?):\/\//.test(s) || s.indexOf("/") !== -1 || /^(material|svg|image|unicode):/.test(s))
            return true;
        try {
            const bare = IconThemeService.bareIconValue(s);
            return !!(bare && DCommon.Paths.resolveIconPath(bare));
        } catch (error) {
            return false;
        }
    }

    function lookupDesktopIcon(query) {
        const q = String(query || "").trim();
        if (!q)
            return "";
        try {
            const lower = q.toLowerCase();
            const stripped = lower.replace(/\.(daemon|service|desktop)$/g, "");
            const candidates = [
                q,
                lower,
                stripped,
                stripped + ".app",
                lower.replace(/\s+/g, "-"),
                lower.replace(/\s+/g, "")
            ];
            for (let i = 0; i < candidates.length; i++) {
                const entry = DesktopEntries.heuristicLookup(candidates[i]);
                if (entry && entry.icon && isResolvableIcon(entry.icon))
                    return entry.icon;
            }
            if (DesktopEntries.applications && DesktopEntries.applications.values) {
                const apps = DesktopEntries.applications.values;
                const compact = lower.replace(/\s+/g, "");
                for (let j = 0; j < apps.length; j++) {
                    const a = apps[j];
                    if (!a || !a.icon || !isResolvableIcon(a.icon))
                        continue;
                    const aName = String(a.name || "").toLowerCase();
                    const aId = String(a.id || "").toLowerCase();
                    if (aName === lower || aId === lower || aId === stripped
                        || aName.indexOf(lower) !== -1 || aId.indexOf(compact) !== -1)
                        return a.icon;
                }
            }
        } catch (error) {
            return "";
        }
        return "";
    }

    function resolveAppIconForNotification(directAppIcon, desktopEntry, appName) {
        const direct = String(directAppIcon || "").trim();
        if (isResolvableIcon(direct))
            return direct;

        const cacheKey = (String(desktopEntry || "") + "|" + String(appName || "")).toLowerCase();
        if (_appIconCache[cacheKey] !== undefined)
            return _appIconCache[cacheKey];

        let found = "";
        if (desktopEntry)
            found = lookupDesktopIcon(desktopEntry);
        if (!found && appName)
            found = lookupDesktopIcon(appName);

        _appIconCache[cacheKey] = found;
        return found || direct;
    }

    readonly property var liveEntries: {
        root.notificationRevision;
        return Logic.snapshots(
            NotificationService.visibleNotifications || [],
            NotificationUrgency.Critical,
            NotificationUrgency.Normal,
            resolveAppIconForNotification
        );
    }

    property var renderedEntries: []
    property int selectedIndex: -1
    property bool exiting: false

    readonly property var cardsModel: renderedEntries.slice(-maxVisible)
    readonly property var activeEntry: {
        if (renderedEntries.length === 0)
            return null;
        const idx = selectedIndex >= 0 && selectedIndex < renderedEntries.length
            ? selectedIndex : renderedEntries.length - 1;
        return renderedEntries[idx];
    }

    onLiveEntriesChanged: Qt.callLater(syncPopups)
    onUserInteractingChanged: applyTimerHolds()
    Component.onCompleted: syncPopups()
    Component.onDestruction: releaseAllTimerHolds()

    function syncPopups() {
        const next = liveEntries;
        if (next.length > 0) {
            exitTimer.stop();
            exiting = false;
            const prev = renderedEntries;
            const currentSource = activeEntry ? activeEntry.source : null;
            if (!Logic.sameEntries(prev, next)) {
                const nextIdx = Logic.resolveSelectedIndex(next, prev, currentSource, selectedIndex, userInteracting);
                renderedEntries = next;
                selectedIndex = nextIdx;
            } else if (selectedIndex < 0 || selectedIndex >= next.length) {
                selectedIndex = next.length - 1;
            }
            if (userInteracting)
                applyTimerHolds();
        } else if (renderedEntries.length > 0 && !exiting) {
            userInteracting = false;
            releaseAllTimerHolds();
            exiting = true;
            if (animationDuration > 0)
                exitTimer.start();
            else
                finishExit();
        }
    }

    function finishExit() {
        renderedEntries = [];
        selectedIndex = -1;
        exiting = false;
    }

    function applyTimerHolds() {
        if (!userInteracting || exiting || sessionLocked) {
            releaseAllTimerHolds();
            return;
        }
        const wrappers = NotificationService.visibleNotifications || [];
        const nextHeld = [];
        for (let i = 0; i < wrappers.length; i++) {
            const w = wrappers[i];
            if (!w || !w.popup || !w.timer)
                continue;
            if (w.timer.running)
                w.timer.stop();
            nextHeld.push(w);
        }
        _heldWrappers = nextHeld;
    }

    function releaseAllTimerHolds() {
        const held = _heldWrappers;
        _heldWrappers = [];
        if (!held || held.length === 0)
            return;
        const live = NotificationService.visibleNotifications || [];
        for (let i = 0; i < held.length; i++) {
            const w = held[i];
            if (!w || live.indexOf(w) === -1 || !w.popup || !w.timer)
                continue;
            if (w.timer.interval > 0)
                w.timer.restart();
        }
    }

    function selectPrev() {
        if (renderedEntries.length <= 1)
            return;
        const idx = selectedIndex >= 0 ? selectedIndex : renderedEntries.length - 1;
        selectedIndex = (idx - 1 + renderedEntries.length) % renderedEntries.length;
    }

    function selectNext() {
        if (renderedEntries.length <= 1)
            return;
        const idx = selectedIndex >= 0 ? selectedIndex : renderedEntries.length - 1;
        selectedIndex = (idx + 1) % renderedEntries.length;
    }

    function liveWrapper(entry) {
        if (!entry || !entry.source || exiting || sessionLocked)
            return null;
        const wrappers = NotificationService.visibleNotifications || [];
        return wrappers.indexOf(entry.source) !== -1 && entry.source.popup ? entry.source : null;
    }

    function activate(entry) {
        const wrapper = liveWrapper(entry);
        if (!wrapper)
            return;
        try {
            Logic.activatePrimary(wrapper);
        } catch (error) {
            console.warn("FullscreenNotificationIsland: activation failed:", error);
        }
    }

    function dismiss(entry) {
        const wrapper = liveWrapper(entry);
        if (wrapper)
            NotificationService.dismissNotification(wrapper);
    }

    function dismissAll() {
        const wrappers = (NotificationService.visibleNotifications || []).slice();
        userInteracting = false;
        releaseAllTimerHolds();
        for (let i = 0; i < wrappers.length; i++) {
            if (wrappers[i])
                NotificationService.dismissNotification(wrappers[i]);
        }
    }

    Timer {
        id: exitTimer
        interval: Math.max(1, root.animationDuration)
        onTriggered: root.finishExit()
    }

    Connections {
        target: NotificationService
        ignoreUnknownSignals: true
        function onVisibleNotificationsChanged() { root.notificationRevision++; }
        function onNotificationDeduplicated() { root.notificationRevision++; }
    }

    Connections {
        target: CompositorService
        ignoreUnknownSignals: true
        function onToplevelsChanged() { root.windowStateRevision++; }
        function onWorkspaceStateChanged() { root.windowStateRevision++; }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            PanelWindow {
                id: win
                required property var modelData

                readonly property bool fullscreenOnScreen: {
                    root.windowStateRevision;
                    root.notificationRevision;
                    CompositorService.windowStateRevision;
                    if (!modelData)
                        return false;
                    try {
                        return CompositorService.fullscreenToplevelOnScreen(modelData);
                    } catch (error) {
                        return false;
                    }
                }
                readonly property bool focusedScreen: {
                    root.windowStateRevision;
                    CompositorService.windowStateRevision;
                    let focused = null;
                    try {
                        focused = CompositorService.getFocusedScreen();
                    } catch (error) {
                        focused = null;
                    }
                    const target = focused || Quickshell.screens[0];
                    return !!target && !!modelData && target.name === modelData.name;
                }
                readonly property bool shouldShow: root.overlayEnabled && !root.sessionLocked
                    && root.renderedEntries.length > 0
                    && (!root.onlyWhenFullscreen || fullscreenOnScreen)
                    && (!root.focusedScreenOnly || focusedScreen)
                readonly property real contentWidth: Math.min(
                    root.islandMode ? Math.max(root.islandWidth, root.expandedWidth) : root.cardWidth,
                    Math.max(1, width - 16)
                )

                onShouldShowChanged: {
                    if (!shouldShow && root.userInteracting)
                        root.userInteracting = false;
                }

                screen: modelData
                color: "transparent"
                visible: shouldShow
                implicitHeight: Math.max(1, Math.ceil(content.height))
                anchors { top: true; left: true; right: true }
                margins.top: root.topMargin
                WlrLayershell.exclusionMode: ExclusionMode.Ignore
                WlrLayershell.exclusiveZone: -1
                WlrLayershell.namespace: "dms:plugins:fullscreen-notification-island"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

                mask: Region {
                    item: !root.exiting && content.presented && presentation.item
                        ? presentation.item.maskItem : null
                }

                Item {
                    id: content
                    property bool presented: false
                    width: win.contentWidth
                    height: presentation.item ? presentation.item.implicitHeight : 0
                    x: root.islandMode
                        ? Math.round((parent.width - width) / 2)
                        : Math.max(8, parent.width - width - root.rightMargin)

                    Loader {
                        id: presentation
                        width: parent.width
                        active: win.shouldShow
                        sourceComponent: root.islandMode ? dynamicIslandFace : cardStack
                        onLoaded: {
                            content.presented = false;
                            Qt.callLater(function() {
                                if (presentation.item && win.shouldShow)
                                    content.presented = true;
                            });
                        }
                        onActiveChanged: {
                            if (!active)
                                content.presented = false;
                        }
                    }
                }

                Component {
                    id: dynamicIslandFace
                    DynamicIslandNotification {
                        width: win.contentWidth
                        notificationData: root.activeEntry
                        currentIndex: root.selectedIndex >= 0 ? root.selectedIndex : Math.max(0, root.renderedEntries.length - 1)
                        totalCount: root.renderedEntries.length
                        maxCompactWidth: Math.min(root.islandWidth, win.contentWidth)
                        expandedWidth: Math.min(root.expandedWidth, win.contentWidth)
                        compactHeight: root.compactHeight
                        animationsEnabled: root.animationsEnabled
                        hoverExpandEnabled: root.hoverExpandEnabled
                        expandByDefault: root.expandByDefault
                        hoverOpenDelay: root.hoverOpenDelay
                        hoverCloseDelay: root.hoverCloseDelay
                        showCount: root.showCount
                        privacyMode: SettingsData.notificationPopupPrivacyMode
                        exiting: root.exiting
                        presented: content.presented
                        onActivated: root.activate(notificationData)
                        onDismissed: root.dismiss(notificationData)
                        onDismissAllRequested: root.dismissAll()
                        onPrevRequested: root.selectPrev()
                        onNextRequested: root.selectNext()
                        onInteractionActiveChanged: function(active) {
                            root.userInteracting = active;
                        }
                    }
                }

                Component {
                    id: cardStack
                    Item {
                        readonly property Item maskItem: stack
                        implicitHeight: stack.implicitHeight
                        opacity: content.presented && !root.exiting ? 1 : 0
                        scale: root.animationsEnabled && (!content.presented || root.exiting) ? 0.96 : 1
                        transformOrigin: Item.Top
                        Behavior on opacity {
                            NumberAnimation { duration: root.animationDuration; easing.type: Easing.OutCubic }
                        }
                        Behavior on scale {
                            NumberAnimation { duration: root.animationDuration; easing.type: Easing.OutCubic }
                        }
                        DListView {
                            id: stack
                            width: parent.width
                            implicitHeight: Math.min(contentHeight, Math.max(1, win.modelData.height - root.topMargin - 16))
                            height: implicitHeight
                            spacing: Theme.spacingS
                            interactive: contentHeight > height
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true
                            model: root.cardsModel
                            delegate: FullscreenNotificationCard {
                                required property var modelData
                                width: stack.width
                                notificationData: modelData
                                privacyMode: SettingsData.notificationPopupPrivacyMode
                                onActivated: root.activate(notificationData)
                                onDismissed: root.dismiss(notificationData)
                            }
                            add: Transition {
                                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: root.animationDuration }
                            }
                            displaced: Transition {
                                NumberAnimation { property: "y"; duration: root.animationDuration; easing.type: Easing.OutCubic }
                            }
                        }
                    }
                }
            }
        }
    }
}
