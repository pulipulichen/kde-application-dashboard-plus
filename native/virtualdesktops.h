// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QVariant>

class VirtualDesktops : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap current READ current NOTIFY currentChanged)
    Q_PROPERTY(bool saving READ saving NOTIFY savingChanged)

public:
    explicit VirtualDesktops(QObject *parent = nullptr);
    QVariantMap current() const { return m_desktops.value(m_currentId).toMap(); }
    bool saving() const { return m_saving; }
    Q_INVOKABLE bool contains(const QString &id) const;
    Q_INVOKABLE void rename(const QString &id, const QString &name, bool clearIcon);

Q_SIGNALS:
    void currentChanged();
    void savingChanged();
    void renameFinished(const QString &id, bool clearIcon, bool success);

private Q_SLOTS:
    void refresh();

private:
    QString m_currentId;
    QVariantMap m_desktops;
    bool m_refreshPending = false;
    bool m_refreshAgain = false;
    bool m_saving = false;
};
