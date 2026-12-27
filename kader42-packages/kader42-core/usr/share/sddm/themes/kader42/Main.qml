import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

Item {
    id: root
    width: 1920
    height: 1080

    readonly property bool isGerman: Qt.locale().name.toLowerCase().startsWith("de")
    readonly property bool isCompact: root.width < 680
    readonly property int currentSessionIndex: sessionCombo.currentIndex >= 0
        ? sessionCombo.currentIndex
        : (sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0)

    readonly property color accentCyan: "#00e5ff"
    readonly property color accentBlue: "#1e6fff"
    readonly property color accentRed: "#ff4d5a"
    readonly property color glassBg: "#d6040d1b"
    readonly property color glassBorder: "#6600d4ff"
    readonly property color inputBg: "#99020812"
    readonly property color textPrimary: "#eaf6ff"
    readonly property color textMuted: "#8fb6d6"

    function doLogin() {
        var username = userModel.count > 0
            ? userCombo.currentText
            : manualUserInput.text.trim()

        if (username.length === 0) {
            errorText.text = isGerman
                ? "Bitte einen Benutzernamen angeben."
                : "Please enter a username."
            return
        }

        errorText.text = ""
        sddm.login(username, passwordInput.text, root.currentSessionIndex)
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            passwordInput.text = ""
            errorText.text = root.isGerman
                ? "Anmeldung fehlgeschlagen – bitte Passwort prüfen."
                : "Login failed — please check your password."
            passwordInput.forceActiveFocus()
            shakeAnim.restart()
        }

        function onLoginSucceeded() {
            errorText.text = ""
        }
    }

    // Dunkler Fallback-Hintergrund gegen kurzes Aufblitzen beim Start
    Rectangle {
        anchors.fill: parent
        color: "#02060e"
    }

    // Hintergrundbild (login-screen.png)
    Image {
        id: bgImage
        anchors.fill: parent
        source: (typeof config !== "undefined" && config.background)
            ? config.background
            : "login-screen.png"
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    // Sehr dezente Vignette oben & unten für optimale Lesbarkeit
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#8001050d" }
            GradientStop { position: 0.22; color: "#0001050d" }
            GradientStop { position: 0.72; color: "#0001050d" }
            GradientStop { position: 1.0; color: "#b301050d" }
        }
    }

    // Uhrzeit & Datum (oben links)
    Column {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 32
        anchors.leftMargin: 36
        spacing: 4

        Text {
            id: clockText
            color: root.textPrimary
            font.pixelSize: root.isCompact ? 42 : 54
            font.weight: Font.Light
        }

        Text {
            id: dateText
            color: root.accentCyan
            font.pixelSize: root.isCompact ? 15 : 17
            opacity: 0.9
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var now = new Date()
            clockText.text = Qt.formatTime(now, "HH:mm")
            dateText.text = Qt.formatDate(
                now,
                root.isGerman ? "dddd, d. MMMM yyyy" : "dddd, MMMM d, yyyy"
            )
        }
    }

    // Sitzungsauswahl & System-Buttons (oben rechts)
    RowLayout {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 28
        anchors.rightMargin: 32
        spacing: 10

        ComboBox {
            id: sessionCombo
            model: sessionModel
            textRole: "name"
            currentIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
            visible: sessionModel.count > 0
            Layout.preferredWidth: root.isCompact ? 140 : 190
            Layout.preferredHeight: 36

            contentItem: Text {
                leftPadding: 12
                rightPadding: 26
                text: sessionCombo.displayText
                color: root.textPrimary
                font.pixelSize: 13
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            indicator: Text {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "\u25BE"
                color: root.accentCyan
                font.pixelSize: 13
            }

            background: Rectangle {
                radius: 8
                color: root.glassBg
                border.width: 1
                border.color: sessionCombo.hovered || sessionCombo.popup.visible
                    ? root.accentCyan
                    : root.glassBorder
            }

            popup: Popup {
                y: sessionCombo.height + 6
                width: Math.max(sessionCombo.width, 200)
                implicitHeight: Math.min(contentItem.implicitHeight + 8, 220)
                padding: 4

                contentItem: ListView {
                    clip: true
                    implicitHeight: contentHeight
                    model: sessionCombo.popup.visible ? sessionCombo.delegateModel : null
                    currentIndex: sessionCombo.highlightedIndex
                    ScrollIndicator.vertical: ScrollIndicator {}
                }

                background: Rectangle {
                    radius: 8
                    color: "#f0040d1b"
                    border.width: 1
                    border.color: root.accentCyan
                }
            }

            delegate: ItemDelegate {
                width: sessionCombo.popup.width - 8
                height: 34
                highlighted: sessionCombo.highlightedIndex === index

                contentItem: Text {
                    text: model.name
                    color: highlighted ? root.accentCyan : root.textPrimary
                    font.pixelSize: 13
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    radius: 6
                    color: highlighted ? "#2e00d4ff" : "transparent"
                }
            }
        }

        Button {
            visible: sddm.canSuspend
            text: "Standby"
            Layout.preferredHeight: 36
            onClicked: sddm.suspend()
            contentItem: Text {
                text: parent.text
                color: parent.hovered ? root.accentCyan : root.textPrimary
                font.pixelSize: 13
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                leftPadding: 10
                rightPadding: 10
            }
            background: Rectangle {
                radius: 8
                color: parent.hovered ? "#2200d4ff" : root.glassBg
                border.width: 1
                border.color: parent.hovered ? root.accentCyan : root.glassBorder
            }
        }

        Button {
            visible: sddm.canReboot
            text: root.isGerman ? "Neustart" : "Reboot"
            Layout.preferredHeight: 36
            onClicked: sddm.reboot()
            contentItem: Text {
                text: parent.text
                color: parent.hovered ? root.accentCyan : root.textPrimary
                font.pixelSize: 13
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                leftPadding: 10
                rightPadding: 10
            }
            background: Rectangle {
                radius: 8
                color: parent.hovered ? "#2200d4ff" : root.glassBg
                border.width: 1
                border.color: parent.hovered ? root.accentCyan : root.glassBorder
            }
        }

        Button {
            visible: sddm.canPowerOff
            text: root.isGerman ? "Ausschalten" : "Shut Down"
            Layout.preferredHeight: 36
            onClicked: sddm.powerOff()
            contentItem: Text {
                text: parent.text
                color: parent.hovered ? root.accentRed : root.textPrimary
                font.pixelSize: 13
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                leftPadding: 10
                rightPadding: 10
            }
            background: Rectangle {
                radius: 8
                color: parent.hovered ? "#26ff4d5a" : root.glassBg
                border.width: 1
                border.color: parent.hovered ? root.accentRed : root.glassBorder
            }
        }
    }

    // Schlanke Login-Leiste (unten, lässt Logo & Roboter frei)
    Rectangle {
        id: loginBar
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 36
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - 40, root.isCompact ? 420 : 780)
        implicitHeight: loginContent.implicitHeight + 28
        radius: 14
        color: root.glassBg
        border.width: 1
        border.color: root.glassBorder

        // Leuchtende Neon-Akzentlinie oben auf der Karte
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            height: 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.35; color: root.accentCyan }
                GradientStop { position: 0.7; color: root.accentBlue }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        ColumnLayout {
            id: loginContent
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            GridLayout {
                Layout.fillWidth: true
                columns: root.isCompact ? 1 : 3
                columnSpacing: 12
                rowSpacing: 10

                // Benutzerauswahl (Dropdown)
                ComboBox {
                    id: userCombo
                    visible: userModel.count > 0
                    model: userModel
                    textRole: "name"
                    currentIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
                    Layout.fillWidth: root.isCompact
                    Layout.preferredWidth: root.isCompact ? -1 : 210
                    Layout.preferredHeight: 44

                    contentItem: Text {
                        leftPadding: 14
                        rightPadding: 28
                        text: userCombo.displayText
                        color: root.textPrimary
                        font.pixelSize: 15
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }

                    indicator: Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u25BE"
                        color: root.accentCyan
                        font.pixelSize: 14
                    }

                    background: Rectangle {
                        radius: 9
                        color: root.inputBg
                        border.width: 1
                        border.color: userCombo.activeFocus || userCombo.popup.visible
                            ? root.accentCyan
                            : "#441e6fff"
                    }

                    popup: Popup {
                        y: -implicitHeight - 6
                        width: Math.max(userCombo.width, 210)
                        implicitHeight: Math.min(contentItem.implicitHeight + 8, 220)
                        padding: 4

                        contentItem: ListView {
                            clip: true
                            implicitHeight: contentHeight
                            model: userCombo.popup.visible ? userCombo.delegateModel : null
                            currentIndex: userCombo.highlightedIndex
                            ScrollIndicator.vertical: ScrollIndicator {}
                        }

                        background: Rectangle {
                            radius: 9
                            color: "#f2040d1b"
                            border.width: 1
                            border.color: root.accentCyan
                        }
                    }

                    delegate: ItemDelegate {
                        width: userCombo.popup.width - 8
                        height: 38
                        highlighted: userCombo.highlightedIndex === index

                        contentItem: Text {
                            text: model.name
                            color: highlighted ? root.accentCyan : root.textPrimary
                            font.pixelSize: 14
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        background: Rectangle {
                            radius: 6
                            color: highlighted ? "#2e00d4ff" : "transparent"
                        }
                    }
                }

                // Fallback-Eingabefeld, falls userModel leer ist
                TextField {
                    id: manualUserInput
                    visible: userModel.count === 0
                    placeholderText: root.isGerman ? "Benutzername" : "Username"
                    placeholderTextColor: root.textMuted
                    color: root.textPrimary
                    font.pixelSize: 15
                    leftPadding: 14
                    rightPadding: 14
                    Layout.fillWidth: root.isCompact
                    Layout.preferredWidth: root.isCompact ? -1 : 210
                    Layout.preferredHeight: 44
                    onAccepted: passwordInput.forceActiveFocus()

                    background: Rectangle {
                        radius: 9
                        color: root.inputBg
                        border.width: 1
                        border.color: manualUserInput.activeFocus ? root.accentCyan : "#441e6fff"
                    }
                }

                // Passwortfeld
                TextField {
                    id: passwordInput
                    echoMode: TextInput.Password
                    placeholderText: root.isGerman ? "Passwort" : "Password"
                    placeholderTextColor: root.textMuted
                    color: root.textPrimary
                    font.pixelSize: 15
                    leftPadding: 14
                    rightPadding: 14
                    selectByMouse: true
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    onAccepted: root.doLogin()

                    background: Rectangle {
                        radius: 9
                        color: root.inputBg
                        border.width: 1
                        border.color: passwordInput.activeFocus ? root.accentCyan : "#441e6fff"
                    }
                }

                // Anmelden-Button
                Button {
                    id: loginButton
                    text: root.isGerman ? "Anmelden" : "Sign In"
                    Layout.fillWidth: root.isCompact
                    Layout.preferredWidth: root.isCompact ? -1 : 145
                    Layout.preferredHeight: 44
                    onClicked: root.doLogin()

                    contentItem: Text {
                        text: loginButton.text
                        color: "#02101d"
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    background: Rectangle {
                        radius: 9
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop {
                                position: 0.0
                                color: loginButton.pressed ? "#00b8d4" : (loginButton.hovered ? "#4df0ff" : "#00d4ff")
                            }
                            GradientStop {
                                position: 1.0
                                color: loginButton.pressed ? "#185cd6" : (loginButton.hovered ? "#3a8bff" : "#1e6fff")
                            }
                        }
                    }
                }
            }

            Text {
                id: errorText
                visible: text.length > 0
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                color: root.accentRed
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
        }
    }

    // Dezente Wackel-Animation bei falschem Passwort
    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: loginBar.anchors; property: "horizontalCenterOffset"; to: -10; duration: 55 }
        NumberAnimation { target: loginBar.anchors; property: "horizontalCenterOffset"; to: 10; duration: 55 }
        NumberAnimation { target: loginBar.anchors; property: "horizontalCenterOffset"; to: -6; duration: 55 }
        NumberAnimation { target: loginBar.anchors; property: "horizontalCenterOffset"; to: 6; duration: 55 }
        NumberAnimation { target: loginBar.anchors; property: "horizontalCenterOffset"; to: 0; duration: 55 }
    }

    Component.onCompleted: {
        passwordInput.forceActiveFocus()
    }
}