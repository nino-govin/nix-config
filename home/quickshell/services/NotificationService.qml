pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root

    property alias notificationModel: notificationListModel
    property alias popupNotificationModel: popupListModel
    readonly property int notificationCount: notificationListModel.count
    readonly property int popupNotificationCount: popupListModel.count
    property int revision: 0
    property int nextUid: 0
    property var expandedApps: ({})
    readonly property var groups: {
        revision;
        const order = [];
        const byApp = {};
        for (let index = 0; index < notificationListModel.count; index++) {
            const record = notificationListModel.get(index);
            if (!byApp[record.appName]) {
                byApp[record.appName] = [];
                order.push(record.appName);
            }
            byApp[record.appName].push({
                uid: record.uid,
                notification: record.notification,
                notificationId: record.notificationId,
                appName: record.appName,
                summary: record.summary,
                body: record.body,
                icon: record.icon,
                receivedAt: record.receivedAt
            });
        }
        return order.map(appName => ({ appName: appName, items: byApp[appName] }));
    }

    function group(appName: string): var {
        return groups.find(entry => entry.appName === appName) || { appName: appName, items: [] };
    }

    function isExpanded(appName: string): bool {
        return expandedApps[appName] === true;
    }

    function toggleExpanded(appName: string): void {
        const next = Object.assign({}, expandedApps);
        if (next[appName])
            delete next[appName];
        else
            next[appName] = true;
        expandedApps = next;
    }

    function clearApp(appName: string): void {
        const tracked = [];
        for (let index = notificationListModel.count - 1; index >= 0; index--) {
            const record = notificationListModel.get(index);
            if (record.appName !== appName)
                continue;
            tracked.push(record.notification);
            removePopupById(record.notificationId);
            notificationListModel.remove(index);
        }
        for (const notification of tracked) {
            if (notification)
                notification.dismiss();
        }
        const next = Object.assign({}, expandedApps);
        delete next[appName];
        expandedApps = next;
    }

    function toggleDoNotDisturb(): void {
        SettingsService.setValue("doNotDisturb", !SettingsService.doNotDisturb);
        if (SettingsService.doNotDisturb)
            popupListModel.clear();
    }

    function iconSource(notification: var): string {
        const source = notification.image || notification.appIcon;
        if (!source)
            return "";
        if (source.startsWith("/") )
            return "file://" + source;
        if (source.includes(":"))
            return source;
        return Quickshell.iconPath(source);
    }

    function notificationRecord(notification: var): var {
        nextUid++;
        return {
            uid: nextUid,
            notification: notification,
            notificationId: notification.id,
            appName: notification.appName || "Notification",
            summary: notification.summary || "Notification",
            body: notification.body || "",
            icon: iconSource(notification),
            receivedAt: new Date()
        };
    }

    function removeById(notificationId: int): void {
        for (let index = 0; index < notificationListModel.count; index++) {
            if (notificationListModel.get(index).notificationId === notificationId) {
                notificationListModel.remove(index);
                break;
            }
        }
        removePopupById(notificationId);
    }

    function removePopupById(notificationId: int): void {
        for (let index = 0; index < popupListModel.count; index++) {
            if (popupListModel.get(index).notificationId === notificationId) {
                popupListModel.remove(index);
                return;
            }
        }
    }

    function dismissById(notificationId: int): void {
        for (let index = 0; index < notificationListModel.count; index++) {
            const record = notificationListModel.get(index);
            if (record.notificationId === notificationId) {
                removeById(notificationId);
                if (record.notification)
                    record.notification.dismiss();
                return;
            }
        }
    }

    function invokeAction(notificationId: int, actionIdentifier: string): void {
        for (let index = 0; index < notificationListModel.count; index++) {
            const record = notificationListModel.get(index);
            if (record.notificationId !== notificationId || !record.notification)
                continue;

            const notification = record.notification;
            for (const action of notification.actions) {
                if (action.identifier !== actionIdentifier)
                    continue;

                const resident = notification.resident;
                action.invoke();
                if (resident)
                    removePopupById(notificationId);
                else
                    removeById(notificationId);
                return;
            }
        }
    }

    function clear(): void {
        const tracked = [];
        for (let index = 0; index < notificationListModel.count; index++)
            tracked.push(notificationListModel.get(index).notification);
        notificationListModel.clear();
        popupListModel.clear();
        expandedApps = {};
        for (const notification of tracked) {
            if (notification)
                notification.dismiss();
        }
    }

    ListModel {
        id: notificationListModel

        onCountChanged: root.revision++
    }
    ListModel { id: popupListModel }

    NotificationServer {
        bodySupported: true
        bodyMarkupSupported: false
        imageSupported: true
        actionsSupported: true
        persistenceSupported: true
        keepOnReload: true

        onNotification: notification => {
            notification.tracked = true;
            root.removeById(notification.id);
            const record = root.notificationRecord(notification);
            notificationListModel.insert(0, record);
            if (!SettingsService.doNotDisturb
                    || notification.urgency === NotificationUrgency.Critical)
                popupListModel.append(record);
        }
    }
}
