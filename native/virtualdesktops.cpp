// SPDX-License-Identifier: GPL-3.0-or-later
#include "virtualdesktops.h"

#include <KX11Extras>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusServiceWatcher>

namespace {
const auto service = QStringLiteral("org.kde.KWin");
const auto path = QStringLiteral("/VirtualDesktopManager");
const auto manager = QStringLiteral("org.kde.KWin.VirtualDesktopManager");
}

VirtualDesktops::VirtualDesktops(QObject *parent) : QObject(parent)
{
    auto bus = QDBusConnection::sessionBus();
    for (const auto &signal : {QStringLiteral("currentChanged"), QStringLiteral("desktopDataChanged"),
                               QStringLiteral("desktopCreated"), QStringLiteral("desktopRemoved")}) {
        bus.connect(service, path, manager, signal, this, SLOT(refresh()));
    }
    connect(KX11Extras::self(), &KX11Extras::desktopNamesChanged, this, &VirtualDesktops::refresh);
    auto *watcher = new QDBusServiceWatcher(service, bus, QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(watcher, &QDBusServiceWatcher::serviceOwnerChanged, this, &VirtualDesktops::refresh);
    refresh();
}

void VirtualDesktops::refresh()
{
    if (m_refreshPending) {
        m_refreshAgain = true;
        return;
    }

    m_refreshPending = true;
    auto call = QDBusMessage::createMethodCall(service, path, QStringLiteral("org.freedesktop.DBus.Properties"),
                                               QStringLiteral("GetAll"));
    call << manager;
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(call, 3000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher]() {
        const QDBusPendingReply<QVariantMap> reply = *watcher;
        watcher->deleteLater();
        m_refreshPending = false;
        if (m_refreshAgain) {
            m_refreshAgain = false;
            refresh();
            return;
        }

        const auto previous = current();
        const auto properties = reply.isError() ? QVariantMap{} : reply.value();
        m_currentId = properties.value(QStringLiteral("current")).toString();
        m_desktops.clear();
        // Plasma 5.27 exposes desktops as an array of (zero-based position, UUID, name).
        const auto value = properties.value(QStringLiteral("desktops"));
        if (value.canConvert<QDBusArgument>()) {
            const auto desktops = value.value<QDBusArgument>();
            desktops.beginArray();
            while (!desktops.atEnd()) {
                uint position;
                QString id;
                QString name;
                desktops.beginStructure();
                desktops >> position >> id >> name;
                desktops.endStructure();
                m_desktops.insert(id, QVariantMap{{QStringLiteral("id"), id},
                                                 {QStringLiteral("name"), name},
                                                 {QStringLiteral("number"), position + 1}});
            }
            desktops.endArray();
        }
        if (current() != previous) {
            Q_EMIT currentChanged();
        }
    });
}

bool VirtualDesktops::contains(const QString &id) const
{
    return !id.isEmpty() && m_desktops.contains(id);
}

void VirtualDesktops::rename(const QString &id, const QString &name, bool clearIcon)
{
    if (m_saving || !contains(id)) {
        Q_EMIT renameFinished(id, clearIcon, false);
        return;
    }

    m_saving = true;
    Q_EMIT savingChanged();
    // KWin applies and persists the name by UUID. Desktop numbers can change.
    auto call = QDBusMessage::createMethodCall(service, path, manager, QStringLiteral("setDesktopName"));
    call << id << name;
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(call, 3000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, id, clearIcon]() {
        const QDBusPendingReply<> reply = *watcher;
        watcher->deleteLater();
        m_saving = false;
        Q_EMIT savingChanged();
        Q_EMIT renameFinished(id, clearIcon, !reply.isError());
        refresh();
    });
}
