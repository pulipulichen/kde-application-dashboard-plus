// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.15 as Controls
import org.kde.kquickcontrolsaddons 2.0 as KQuickAddons
import org.kde.plasma.components 3.0 as PC3
import org.kde.plasma.core 2.0 as PlasmaCore
import "dashboardplusnative" 1.0 as DashboardPlus

Item {
    id: header

    property var configuration
    property string editingId: ""
    property string iconTargetId: ""
    property string resetTargetId: ""
    property string resetName: ""
    property bool saveFailed: false

    readonly property var desktop: desktops.current
    readonly property string desktopId: desktop.id || ""
    readonly property string defaultName: desktopId ? i18nd("kwin", "Desktop %1", desktop.number) : ""
    readonly property string desktopName: desktop.name || defaultName
    readonly property bool editing: editingId !== ""
    readonly property bool capturingKeys: editing || resetDialog.visible || iconTargetId !== ""
    readonly property bool showActions: hover.hovered && !editing
    readonly property var icons: {
        try {
            var value = JSON.parse(configuration ? configuration.desktopIcons || "{}" : "{}");
            return value && typeof value === "object" && !Array.isArray(value) ? value : {};
        } catch (error) {
            return {};
        }
    }
    readonly property var desktopIcon: icons[desktopId] || {}
    readonly property bool hasIcon: (desktopIcon.kind === "icon" || desktopIcon.kind === "emoji") && !!desktopIcon.value
    readonly property bool canReset: hasIcon || (desktopName !== defaultName
                                                  && desktopName !== "Desktop " + desktop.number)

    signal editingFinished()

    implicitHeight: desktopRow.height
    visible: !!configuration && configuration.showVirtualDesktopName && desktopId !== "" && width > 0

    function saveIcon(id, icon) {
        var updatedIcons = Object.assign({}, icons);
        if (icon && desktops.contains(id)) {
            updatedIcons[id] = {kind: "icon", value: icon};
        } else if (!icon) {
            delete updatedIcons[id];
        } else {
            return;
        }
        configuration.desktopIcons = JSON.stringify(updatedIcons);
    }

    function beginEditing() {
        if (desktops.saving || editing) {
            return;
        }
        saveFailed = false;
        editor.text = desktopName;
        editingId = desktopId;
        editor.forceActiveFocus();
        editor.selectAll();
    }

    function finishEditing(save) {
        if (!editing) {
            return;
        }
        var id = editingId;
        var name = editor.text.trim() || defaultName;
        editingId = "";
        if (save && name !== desktopName) {
            desktops.rename(id, name, false);
        }
        editingFinished();
    }

    function dismiss() {
        editingId = "";
        iconTargetId = "";
        if (resetDialog) {
            resetDialog.close();
        }
        saveFailed = false;
    }

    onDesktopIdChanged: dismiss()
    onDefaultNameChanged: {
        if (resetDialog && resetDialog.visible) {
            resetDialog.close();
        }
    }
    onVisibleChanged: {
        if (!visible) {
            dismiss();
        }
    }

    DashboardPlus.VirtualDesktops {
        id: desktops
        onRenameFinished: function(id, clearIcon, success) {
            if (success && clearIcon) {
                header.saveIcon(id, "");
            }
            if (id === header.desktopId && header.visible) {
                header.saveFailed = !success;
            }
        }
    }

    Row {
        id: desktopRow
        spacing: PlasmaCore.Units.smallSpacing
        height: Math.max(32, editor.implicitHeight)

        HoverHandler { id: hover }

        Controls.AbstractButton {
            id: iconButton
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            height: width
            visible: header.hasIcon || header.showActions || header.editing
            opacity: header.hasIcon || !header.editing ? 1 : 0
            enabled: !header.editing && !desktops.saving
            hoverEnabled: true
            focusPolicy: Qt.ClickFocus
            text: header.hasIcon ? i18n("Change desktop icon") : i18n("Add desktop icon")
            Controls.ToolTip.visible: hovered && enabled
            Controls.ToolTip.text: iconButton.text
            onClicked: header.iconTargetId = header.desktopId

            contentItem: Item {
                PlasmaCore.IconItem {
                    anchors.fill: parent
                    visible: header.desktopIcon.kind !== "emoji"
                    source: header.hasIcon ? header.desktopIcon.value : "list-add"
                }
                Text {
                    anchors.fill: parent
                    visible: header.desktopIcon.kind === "emoji"
                    text: visible ? header.desktopIcon.value : ""
                    textFormat: Text.PlainText
                    font.pixelSize: 26
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        Item {
            id: nameSlot
            height: parent.height
            // Keep room for hover actions within this column. Search and tabs
            // are independently positioned in the surrounding dashboard.
            readonly property int reservedWidth: editButton.width + 2 * desktopRow.spacing
                + (header.hasIcon ? iconButton.width + removeButton.width + desktopRow.spacing : iconButton.width)
                + (header.canReset ? resetButton.width + desktopRow.spacing : 0)
            width: Math.max(0, Math.min(header.width - reservedWidth,
                header.editing ? 280 : nameLabel.implicitWidth))

            PC3.Label {
                id: nameLabel
                anchors.fill: parent
                visible: !header.editing
                text: header.desktopName
                textFormat: Text.PlainText
                font.pixelSize: 24
                color: PlasmaCore.Theme.textColor
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            MouseArea {
                anchors.fill: parent
                visible: nameLabel.visible
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: header.beginEditing()
                Controls.ToolTip.visible: containsMouse && nameLabel.truncated
                Controls.ToolTip.text: header.desktopName
            }

            PC3.TextField {
                id: editor
                anchors.fill: parent
                visible: header.editing
                font.pixelSize: 24
                leftPadding: 0
                rightPadding: 0
                color: PlasmaCore.Theme.textColor
                selectionColor: PlasmaCore.Theme.highlightColor
                selectByMouse: true
                background: null
                Accessible.name: i18n("Rename virtual desktop")
                onAccepted: header.finishEditing(true)

                Keys.onPressed: function(event) {
                    if (inputMethodComposing) {
                        return;
                    }
                    if (event.key === Qt.Key_Escape) {
                        event.accepted = true;
                        header.finishEditing(false);
                    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab
                               || event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                        event.accepted = true;
                    }
                }
            }
        }

        HeaderButton {
            id: editButton
            visible: header.showActions
            text: i18n("Rename virtual desktop")
            icon.name: "document-edit"
            onClicked: header.beginEditing()
        }

        HeaderButton {
            id: removeButton
            visible: header.showActions && header.hasIcon
            text: i18n("Remove desktop icon")
            icon.name: "edit-clear"
            onClicked: header.saveIcon(header.desktopId, "")
        }

        HeaderButton {
            id: resetButton
            visible: header.showActions && header.canReset
            text: i18n("Reset to %1", header.defaultName)
            icon.name: "edit-undo"
            onClicked: {
                header.saveFailed = false;
                header.resetTargetId = header.desktopId;
                header.resetName = header.defaultName;
                resetDialog.open();
            }
        }
    }

    component HeaderButton: Controls.AbstractButton {
        id: button
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        height: width
        enabled: !desktops.saving
        hoverEnabled: true
        focusPolicy: Qt.ClickFocus
        Controls.ToolTip.visible: hovered
        Controls.ToolTip.text: button.text

        contentItem: PlasmaCore.IconItem {
            source: button.icon.name
        }
    }

    PC3.Label {
        anchors.top: desktopRow.bottom
        width: parent.width
        visible: header.saveFailed
        wrapMode: Text.WordWrap
        text: i18n("Could not save the desktop name.")
    }

    // A new chooser reports an icon even when the previous desktop used the same one.
    // Parent the native dialog to the header's window for correct focus and modality.
    Loader {
        active: header.iconTargetId !== ""
        sourceComponent: Item {
            KQuickAddons.IconDialog {
                id: iconDialog
                title: i18n("Choose desktop icon")
                onIconNameChanged: {
                    if (iconName && header.iconTargetId) {
                        header.saveIcon(header.iconTargetId, iconName);
                    }
                }
                onVisibleChanged: {
                    if (!visible && header.iconTargetId) {
                        var target = header.iconTargetId;
                        Qt.callLater(function() {
                            if (header.iconTargetId === target) {
                                header.iconTargetId = "";
                                header.editingFinished();
                            }
                        });
                    }
                }
            }
            Component.onCompleted: iconDialog.open()
        }
    }

    Controls.Dialog {
        id: resetDialog
        anchors.centerIn: Controls.Overlay.overlay
        width: Math.min(400, header.Window.window ? header.Window.window.width : 400)
        modal: true
        focus: true
        title: i18n("Reset virtual desktop")
        standardButtons: Controls.Dialog.Ok | Controls.Dialog.Cancel
        closePolicy: Controls.Popup.CloseOnEscape
        contentItem: PC3.Label {
            wrapMode: Text.WordWrap
            text: i18n("Reset the name to %1 and remove its custom icon?", header.resetName)
        }
        onAccepted: desktops.rename(header.resetTargetId, header.resetName, true)
        onClosed: {
            header.resetTargetId = "";
            header.editingFinished();
        }
    }
}
