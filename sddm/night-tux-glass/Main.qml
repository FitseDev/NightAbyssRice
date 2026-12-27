import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects

Rectangle {
    id: root

    width: 1920
    height: 1080
    color: "#FF000000"

    property string feedback: ""

    function tryLogin() {
        var username = userField.text.trim()

        if (username.length === 0) {
            feedback = "Enter your username."
            userField.forceActiveFocus()
            return
        }

        if (sessionBox.currentIndex < 0) {
            feedback = "Select a desktop session."
            return
        }

        feedback = "Checking credentials..."
        sddm.login(username, passwordField.text, sessionBox.currentIndex)
    }

    // Full-screen Tux wallpaper.
    Image {
        id: wallpaper

        anchors.fill: parent
        source: Qt.resolvedUrl("Backgrounds/Tux.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: false
        smooth: true
    }

    // Slight dimming across the entire image.
    Rectangle {
        anchors.fill: parent
        color: "#30000000"
    }

    // Full-height left overlay, 35% of the display.
    Item {
        id: panel

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        width: parent.width * 0.35
        clip: true
        z: 2

        // Capture the part of the image underneath this panel.
        ShaderEffectSource {
            id: blurredSource

            width: panel.width
            height: panel.height
            sourceItem: wallpaper
            sourceRect: Qt.rect(0, 0, panel.width, panel.height)
            live: true
            hideSource: false
        }

        // Real blur behind the panel when Qt Quick Effects is available.
        MultiEffect {
            anchors.fill: parent
            source: blurredSource
            blurEnabled: true
            blur: 0.72
            blurMax: 48
            autoPaddingEnabled: false
        }

        // Smoky black tint over the blurred image.
        Rectangle {
            anchors.fill: parent
            color: "#B80A0A0A"
            border.width: 1
            border.color: "#35FFFFFF"
        }

        // Fine glass edge on the right.
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 1
            color: "#66FFFFFF"
        }

        // Login form, vertically centered in the glass panel.
        Column {
            id: loginForm

            width: parent.width - 104
            anchors.centerIn: parent
            spacing: 13

            Row {
                width: parent.width
                spacing: 13

                Rectangle {
                    width: 46
                    height: 46
                    radius: 12
                    color: "#FFFFFFFF"

                    Text {
                        anchors.centerIn: parent
                        text: "N"
                        color: "#FF080808"
                        font.pixelSize: 27
                        font.bold: true
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Text {
                        text: "NIGHTABYSSRICE"
                        color: "#FFFFFFFF"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                        font.bold: true
                    }

                    Text {
                        text: "PRIVATE SESSION"
                        color: "#FFBDBDBD"
                        font.pixelSize: 10
                        font.letterSpacing: 2
                    }
                }
            }

            Item { width: 1; height: 13 }

            Text {
                text: "Welcome back."
                color: "#FFFFFFFF"
                font.pixelSize: 32
                font.weight: Font.DemiBold
            }

            Text {
                text: "Sign in to continue."
                color: "#FFBDBDBD"
                font.pixelSize: 14
            }

            Item { width: 1; height: 8 }

            Text {
                text: "USERNAME"
                color: "#FFD0D0D0"
                font.pixelSize: 10
                font.letterSpacing: 1.5
            }

            Controls.TextField {
                id: userField

                width: parent.width
                height: 48
                text: userModel.lastUser
                placeholderText: "Username"
                placeholderTextColor: "#FF9D9D9D"
                color: "#FFFFFFFF"
                font.pixelSize: 15
                leftPadding: 14
                rightPadding: 14
                selectByMouse: true

                background: Rectangle {
                    radius: 10
                    color: "#F01C1C1C"
                    border.width: 1
                    border.color: userField.activeFocus
                                  ? "#FFFFFFFF" : "#FF626262"
                }

                onAccepted: passwordField.forceActiveFocus()
            }

            Text {
                text: "PASSWORD"
                color: "#FFD0D0D0"
                font.pixelSize: 10
                font.letterSpacing: 1.5
            }

            Controls.TextField {
                id: passwordField

                width: parent.width
                height: 48
                placeholderText: "Password"
                placeholderTextColor: "#FF9D9D9D"
                color: "#FFFFFFFF"
                font.pixelSize: 15
                leftPadding: 14
                rightPadding: 14
                selectByMouse: true
                echoMode: TextInput.Password

                background: Rectangle {
                    radius: 10
                    color: "#F01C1C1C"
                    border.width: 1
                    border.color: passwordField.activeFocus
                                  ? "#FFFFFFFF" : "#FF626262"
                }

                onAccepted: root.tryLogin()
            }

            Item { width: 1; height: 4 }

            Text {
                text: "DESKTOP SESSION"
                color: "#FFD0D0D0"
                font.pixelSize: 10
                font.letterSpacing: 1.5
            }

            Controls.ComboBox {
                id: sessionBox

                width: parent.width
                height: 46
                model: sessionModel
                textRole: "name"
                currentIndex: Math.max(0, sessionModel.lastIndex)
                font.pixelSize: 14

                contentItem: Text {
                    leftPadding: 14
                    rightPadding: 38
                    text: sessionBox.displayText
                    color: "#FFFFFFFF"
                    font: sessionBox.font
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }

                indicator: Text {
                    x: sessionBox.width - width - 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: sessionBox.popup.visible ? "▴" : "▾"
                    color: "#FFFFFFFF"
                    font.pixelSize: 18
                }

                background: Rectangle {
                    radius: 10
                    color: "#F01C1C1C"
                    border.width: 1
                    border.color: sessionBox.activeFocus
                                  ? "#FFFFFFFF" : "#FF626262"
                }

                delegate: Controls.ItemDelegate {
                    required property string name
                    required property int index

                    width: sessionBox.width
                    highlighted: sessionBox.highlightedIndex === index

                    contentItem: Text {
                        text: name
                        color: sessionBox.highlightedIndex === index
                               ? "#FF080808" : "#FFFFFFFF"
                        font.pixelSize: 14
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                    }

                    background: Rectangle {
                        radius: 7
                        color: sessionBox.highlightedIndex === index
                               ? "#FFFFFFFF" : "#FF282828"
                    }
                }

                popup: Controls.Popup {
                    y: sessionBox.height + 4
                    width: sessionBox.width
                    padding: 5
                    implicitHeight: Math.min(contentItem.implicitHeight, 260)

                    contentItem: ListView {
                        clip: true
                        implicitHeight: contentHeight
                        model: sessionBox.popup.visible
                               ? sessionBox.delegateModel : null
                        currentIndex: sessionBox.highlightedIndex
                    }

                    background: Rectangle {
                        radius: 11
                        color: "#F0161616"
                        border.width: 1
                        border.color: "#FF777777"
                    }
                }
            }

            Text {
                width: parent.width
                text: root.feedback
                color: "#FFE0E0E0"
                font.pixelSize: 11
                wrapMode: Text.Wrap
                visible: root.feedback !== ""
            }

            Controls.Button {
                id: loginButton

                width: parent.width
                height: 50
                text: "SIGN IN   →"
                onClicked: root.tryLogin()

                background: Rectangle {
                    radius: 10
                    color: loginButton.down ? "#FFDDDDDD" : "#FFFFFFFF"
                }

                contentItem: Text {
                    text: loginButton.text
                    color: "#FF080808"
                    font.pixelSize: 14
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        // Power buttons pinned to the bottom of the glass panel.
        Row {
            id: powerControls

            width: panel.width - 80
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 30
            spacing: 8

            Controls.Button {
                id: suspendButton
                width: (powerControls.width - 16) / 3
                height: 40
                visible: sddm.canSuspend
                text: "SLEEP"
                onClicked: sddm.suspend()

                background: Rectangle {
                    radius: 9
                    color: suspendButton.down ? "#FF444444" : "#50111111"
                    border.color: "#55FFFFFF"
                    border.width: 1
                }

                contentItem: Text {
                    text: suspendButton.text
                    color: "#FFFFFFFF"
                    font.pixelSize: 10
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Controls.Button {
                id: rebootButton
                width: (powerControls.width - 16) / 3
                height: 40
                visible: sddm.canReboot
                text: "RESTART"
                onClicked: sddm.reboot()

                background: Rectangle {
                    radius: 9
                    color: rebootButton.down ? "#FF444444" : "#50111111"
                    border.color: "#55FFFFFF"
                    border.width: 1
                }

                contentItem: Text {
                    text: rebootButton.text
                    color: "#FFFFFFFF"
                    font.pixelSize: 10
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Controls.Button {
                id: shutdownButton
                width: (powerControls.width - 16) / 3
                height: 40
                visible: sddm.canPowerOff
                text: "POWER OFF"
                onClicked: sddm.powerOff()

                background: Rectangle {
                    radius: 9
                    color: shutdownButton.down ? "#FF444444" : "#50111111"
                    border.color: "#55FFFFFF"
                    border.width: 1
                }

                contentItem: Text {
                    text: shutdownButton.text
                    color: "#FFFFFFFF"
                    font.pixelSize: 10
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            root.feedback = "Login failed. Check your credentials."
            passwordField.text = ""
            passwordField.forceActiveFocus()
        }

        function onInformationMessage(message) {
            root.feedback = message
        }
    }

    Component.onCompleted: {
        if (userField.text.length > 0)
            passwordField.forceActiveFocus()
        else
            userField.forceActiveFocus()
    }
}
