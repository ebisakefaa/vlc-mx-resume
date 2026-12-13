/*****************************************************************************
 * Copyright (C) 2020 VLC authors and VideoLAN
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * ( at your option ) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston MA 02110-1301, USA.
 *****************************************************************************/

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

import VLC.MainInterface
import VLC.Player
import VLC.Style
import VLC.Widgets as Widgets
import VLC.Util

FocusScope {
    id: resumePanel

    property int maxWidth: VLCStyle.dp(480)
    property string _resumedTime: ""

    implicitWidth: Math.min(maxWidth, contentRow.implicitWidth + VLCStyle.margin_normal * 2)
    implicitHeight: contentRow.implicitHeight + VLCStyle.margin_small * 2

    visible: false
    enabled: visible

    Accessible.role: Accessible.Dialog
    Accessible.name: qsTr("Resume notification")

    signal hidden()

    function _captureResumedTime() {
        if (!resumePanel.visible || _resumedTime !== "")
            return
        const formatted = Player.time.formatHMS(0)
        if (formatted && formatted !== "--:--" && formatted !== "00:00" && formatted !== "00:00:00")
            _resumedTime = formatted
    }

    function showResumePanel() {
        _resumedTime = ""
        resumePanel.visible = true
        _captureResumedTime()
        resumeTimeout.restart()
    }

    function hideResumePanel() {
        if (!resumePanel.visible && !resumeTimeout.running)
            return
        resumeTimeout.stop()
        resumePanel.visible = false
        Player.acknowledgeRestoreCallback()
        hidden()
    }

    Timer {
        id: resumeTimeout
        interval: 5000
        onTriggered: hideResumePanel()
    }

    Connections {
        target: Player
        function onPlaybackRestoreQueried() {
            if (Player.canRestorePlayback) {
                showResumePanel()
            } else {
                hideResumePanel()
            }
        }
        function onTimeChanged() {
            _captureResumedTime()
        }
    }

    readonly property ColorContext colorContext: ColorContext {
        id: theme
        colorSet: ColorContext.Window
    }

    Component.onCompleted: {
        if (Player.canRestorePlayback) {
            showResumePanel()
        }
    }

    Navigation.cancelAction: function() {
        hideResumePanel()
    }

    Rectangle {
        anchors.fill: parent
        radius: VLCStyle.dp(8)
        color: theme.bg.primary
        opacity: 0.92
        border.width: VLCStyle.dp(1)
        border.color: theme.border
    }

    RowLayout {
        id: contentRow

        anchors.fill: parent
        anchors.leftMargin: VLCStyle.margin_normal
        anchors.rightMargin: VLCStyle.margin_normal
        anchors.topMargin: VLCStyle.margin_small
        anchors.bottomMargin: VLCStyle.margin_small
        spacing: VLCStyle.margin_small

        T.Label {
            id: label

            Layout.fillWidth: true
            color: theme.fg.primary
            font.pixelSize: VLCStyle.fontSize_normal
            font.bold: true
            elide: Text.ElideRight

            text: resumePanel._resumedTime !== ""
                  ? qsTr("Resumed from %1").arg(resumePanel._resumedTime)
                  : qsTr("Resumed playback")
        }

        Widgets.ButtonExt {
            id: startOverBtn

            text: qsTr("Start over")
            AccessibleCompat.id: "resumeStartOverButton"

            font.bold: true
            color: theme.accent
            onClicked: {
                Player.position = 0.0
                hideResumePanel()
            }

            Navigation.parentItem: resumePanel
            Navigation.rightItem: closeBtn
            Keys.priority: Keys.AfterItem
            Keys.onPressed: (event) => startOverBtn.Navigation.defaultKeyAction(event)
        }

        Widgets.ButtonExt {
            id: closeBtn

            text: qsTr("Dismiss")
            AccessibleCompat.id: "resumeDismissButton"

            font.bold: true
            color: theme.fg.primary
            onClicked: hideResumePanel()

            Navigation.parentItem: resumePanel
            Navigation.leftItem: startOverBtn
            Keys.priority: Keys.AfterItem
            Keys.onPressed: (event) => closeBtn.Navigation.defaultKeyAction(event)
        }
    }
}
