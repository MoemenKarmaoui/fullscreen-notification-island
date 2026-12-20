.pragma library

function numberSetting(data, key, fallback, minimum, maximum) {
    const value = data ? data[key] : undefined;
    const number = typeof value === "number" || (typeof value === "string" && value.trim() !== "") ? Number(value) : NaN;
    return Math.round(Math.max(minimum, Math.min(maximum, isFinite(number) ? number : fallback)));
}

function boolSetting(data, key, fallback) {
    return data && typeof data[key] === "boolean" ? data[key] : fallback;
}

// Decode once, after removing markup, so escaped literal tags stay visible.
function plainText(value) {
    const named = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " " };
    return String(value || "")
        .replace(/<\/?(?:br|p|div|li)\b[^>]*>/gi, " ")
        .replace(/<\/?[a-zA-Z][^>]*>/g, "")
        .replace(/&(#x[0-9a-f]+|#\d+|amp|lt|gt|quot|apos|nbsp);/gi, function(match, entity) {
            const key = entity.toLowerCase();
            if (key.charAt(0) !== "#")
                return named[key];
            const code = key.charAt(1) === "x" ? parseInt(key.slice(2), 16) : parseInt(key.slice(1), 10);
            return code > 0 && code <= 0x10ffff && !(code >= 0xd800 && code <= 0xdfff) ? String.fromCodePoint(code) : "\ufffd";
        })
        .replace(/\s+/g, " ").trim();
}

function formatSummaryTemplate(template, ctx) {
    return String(template || "{summary}")
        .replace(/\{summary\}/g, ctx.summary || "")
        .replace(/\{body\}/g, ctx.body || "")
        .replace(/\{appName\}/g, ctx.appName || "")
        .trim();
}

function resolveAppIcon(wrapper, iconResolver) {
    const directAppIcon = String(wrapper.appIcon || "").trim();
    const desktopEntry = String(wrapper.desktopEntry || "").trim();
    const appName = plainText(wrapper.appName);
    if (typeof iconResolver === "function") {
        const resolved = iconResolver(directAppIcon, desktopEntry, appName);
        if (resolved)
            return String(resolved);
    }
    return directAppIcon;
}

// Only `source` points to a live DMS object. All displayed fields survive its
// destruction, allowing transient notifications to finish their exit animation.
function snapshots(wrappers, criticalUrgency, normalUrgency, iconResolver) {
    const result = [];
    if (!wrappers)
        return result;
    for (let i = 0; i < wrappers.length; i++) {
        const w = wrappers[i];
        if (!w || !w.popup)
            continue;
        const appName = plainText(w.appName) || "Notification";
        let summary = plainText(w.summary) || appName;
        const body = plainText(w.body);
        const rawImage = String(w.image || "");
        let hasContentImage = !!w.hasDisplayImage && String(w.displayImage || "").length > 0;
        let contentImage = hasContentImage ? String(w.displayImage || "") : "";
        let appIcon = resolveAppIcon(w, iconResolver);
        let fallbackIconName = String(w.fallbackIconName || "material:notifications");
        const summarized = !!w.islandPresentation;
        if (summarized) {
            summary = formatSummaryTemplate(w.islandPresentation.title, {
                summary: summary,
                body: body,
                appName: appName
            }) || summary;
            fallbackIconName = "material:" + (w.islandPresentation.icon || "event");
            hasContentImage = false;
            contentImage = "";
            if (!appIcon)
                appIcon = fallbackIconName;
        }
        const actions = w.actions || [];
        let primaryAction = null;
        for (let j = 0; j < actions.length; j++) {
            if (actions[j] && actions[j].identifier === "default") {
                primaryAction = actions[j];
                break;
            }
        }
        if (!primaryAction && actions.length > 0)
            primaryAction = actions[0];
        const actionLabel = primaryAction ? (plainText(primaryAction.text) || "Open") : "";
        const critical = w.urgency === criticalUrgency;
        const important = !critical && w.urgency === normalUrgency && fallbackIconName.indexOf("material:battery") === 0;
        result.push({
            source: w,
            appName: appName,
            summary: summary,
            body: body,
            timeStr: String(w.timeStr || ""),
            rawImage: rawImage,
            hasContentImage: hasContentImage,
            contentImage: contentImage,
            displayImage: String(w.displayImage || ""),
            appIcon: appIcon,
            fallbackIconName: fallbackIconName,
            fallbackText: appName.charAt(0).toUpperCase(),
            urgency: w.urgency,
            critical: critical,
            important: important,
            summarized: summarized,
            hasAction: actionLabel.length > 0,
            actionLabel: actionLabel
        });
    }
    return result;
}

function sameEntries(a, b) {
    if (!a || !b || a.length !== b.length)
        return false;
    const keys = [
        "source", "appName", "summary", "body", "timeStr",
        "rawImage", "hasContentImage", "contentImage", "appIcon",
        "fallbackIconName", "urgency", "summarized", "actionLabel"
    ];
    for (let i = 0; i < a.length; i++) {
        for (let j = 0; j < keys.length; j++) {
            if (a[i][keys[j]] !== b[i][keys[j]])
                return false;
        }
    }
    return true;
}

// Keep the user's currently viewed notification stable while hovering/expanded;
// otherwise jump cleanly to the newest incoming notification.
function resolveSelectedIndex(nextEntries, prevEntries, currentSource, currentIndex, userInteracting) {
    if (!nextEntries || nextEntries.length === 0)
        return -1;
    const prevNewest = prevEntries && prevEntries.length > 0 ? prevEntries[prevEntries.length - 1].source : null;
    const nextNewest = nextEntries[nextEntries.length - 1].source;
    const hasNewArrival = nextNewest !== prevNewest;

    if (hasNewArrival && !userInteracting)
        return nextEntries.length - 1;

    if (currentSource) {
        for (let i = 0; i < nextEntries.length; i++) {
            if (nextEntries[i].source === currentSource)
                return i;
        }
    }

    if (currentIndex >= 0 && currentIndex < nextEntries.length)
        return currentIndex;

    return nextEntries.length - 1;
}

function activatePrimary(wrapper) {
    if (!wrapper)
        return false;
    const actions = wrapper.actions || [];
    let action = null;
    for (let i = 0; i < actions.length; i++) {
        if (actions[i] && actions[i].identifier === "default") {
            action = actions[i];
            break;
        }
    }
    if (!action && actions.length > 0)
        action = actions[0];
    if (!action) {
        wrapper.popup = false;
        return false;
    }
    const resident = wrapper.notification && wrapper.notification.resident;
    action.invoke();
    if (resident)
        wrapper.popup = false;
    return true;
}
