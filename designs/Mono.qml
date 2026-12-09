import QtQuick
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons as Commons

// Mono (райс Mono — экран блокировки с видео agridyne/dotfiles-dt на r/unixporn, его Plasma-лок; код свой, пароль и
// PAM — стоковые Omarchy): фон — его живое видео Digital Gaze (0r-gaze.mp4, без звука; пока не пошло — кадр 0r-gaze-still.jpg темы mono-dark), сверху по центру — крупные полупрозрачные часы «7:08 PM» и дата «Sunday, May 17, 2026» JetBrains Mono;
// по центру — круглый аватар (~/.face, без него — кадр с девушкой в VR-шлеме), имя, тёмное поле пароля с «глазом» и
// отдельной кнопкой-стрелкой, под ним — что играет и пауза; внизу — круглые кнопки «Sleep» и «Switch User».
DesignBase {
  id: root
  field: pw

  readonly property string mono: Qt.fontFamilies().indexOf("JetBrainsMono Nerd Font") !== -1 ? "JetBrainsMono Nerd Font" : root.font
  readonly property real s: height / 1080 * 1.2
  readonly property string themeBg: Quickshell.env("HOME") + "/.config/omarchy/themes/mono-dark/backgrounds/"
  readonly property color soft: Qt.rgba(0.86, 0.86, 0.87, 0.75)
  readonly property var player: {
    var l = Mpris.players.values
    for (var i = 0; i < l.length; i++) if (l[i].isPlaying) return l[i]
    return l.length ? l[0] : null
  }

  property date now: new Date()
  Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

  Rectangle { anchors.fill: parent; color: "#141416" }
  Image {
    id: bg
    anchors.fill: parent
    source: root.loadBackground ? "file://" + root.themeBg + "0r-gaze-still.jpg" : ""
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    sourceSize.width: width; sourceSize.height: height
  }
  // живые обои, как у него: само видео Digital Gaze поверх кадра (кадр виден, пока видео не пошло)
  Video {
    id: live
    anchors.fill: parent
    visible: root.loadBackground && playbackState === MediaPlayer.PlayingState
    source: root.loadBackground ? "file://" + root.themeBg + "0r-gaze.mp4" : ""
    fillMode: VideoOutput.PreserveAspectCrop
    loops: MediaPlayer.Infinite
    muted: true
    autoPlay: true
  }
  Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, bg.status === Image.Ready ? 0.12 : 0) }

  property real ui_: 0
  NumberAnimation on ui_ { from: 0; to: 1; duration: root.reduceMotion ? 0 : 500; easing.type: Easing.OutCubic; running: true }

  Item {
    anchors.fill: parent
    opacity: root.ui_

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.height * 0.19 - height / 2
      text: Qt.formatTime(root.now, root.clock24 ? "HH:mm" : "h:mm AP")
      color: Qt.rgba(0.55, 0.55, 0.56, 0.85)
      font.family: root.mono; font.pixelSize: 76 * root.s
    }
    Text {
      visible: root.showDate
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.height * 0.25 - height / 2
      text: Qt.locale("en_US").toString(root.now, "dddd, MMMM d, yyyy")
      color: Qt.rgba(0.55, 0.55, 0.56, 0.85)
      font.family: root.mono; font.pixelSize: 22 * root.s
    }

    // аватар: круг с серой каймой, картинка обрезана круглой маской
    Rectangle {
      id: avatar
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.height * 0.449 - height / 2
      width: 92 * root.s; height: width; radius: width / 2
      color: "#2a2a2c"
      border.width: 2 * root.s; border.color: Qt.rgba(0.6, 0.6, 0.62, 0.7)
      Item {
        id: avatarPic
        anchors.fill: parent; anchors.margins: 2 * root.s
        visible: false
        layer.enabled: true
        Image {
          id: faceImg
          anchors.fill: parent
          source: "file://" + Quickshell.env("HOME") + "/.face"
          fillMode: Image.PreserveAspectCrop
          visible: status === Image.Ready
        }
        Image {
          anchors.fill: parent
          visible: faceImg.status !== Image.Ready
          source: "file://" + root.themeBg + "0r-still.jpg"
          sourceClipRect: Qt.rect(1170, 380, 900, 900)
          fillMode: Image.PreserveAspectCrop
        }
      }
      Rectangle { id: avatarMask; anchors.fill: avatarPic; radius: width / 2; visible: false; layer.enabled: true }
      MultiEffect {
        anchors.fill: avatarPic
        source: avatarPic
        maskEnabled: true
        maskSource: avatarMask
      }
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.height * 0.516 - height / 2
      text: root.userName.charAt(0).toUpperCase() + root.userName.slice(1)
      color: root.soft; font.family: root.mono; font.pixelSize: 15 * root.s
    }

    // поле пароля и стрелка
    Item {
      id: face
      property real shake: 0
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.horizontalCenterOffset: shake * root.s
      y: root.height * 0.554 - height / 2
      width: 216 * root.s; height: 22 * root.s
      Rectangle {
        width: 186 * root.s; height: parent.height; radius: 2 * root.s
        color: Qt.rgba(0.25, 0.25, 0.26, 0.85)
        border.width: 1; border.color: root.failureMessage.length > 0 ? Commons.Color.urgent : Qt.rgba(1, 1, 1, 0.12)
        PasswordField {
          id: pw
          host: root
          anchors { fill: parent; leftMargin: 6 * root.s; rightMargin: 22 * root.s }
          bare: true
          fieldWidth: width
          fieldHeight: height
          fieldFontSize: 10 * root.s
          dotFontSize: 10 * root.s
          dotLetterSpacing: 2 * root.s
          textAlignment: TextInput.AlignLeft
          fontFamily: root.mono
          textColor: "#e4e4e5"
          placeholderColor: Qt.rgba(1, 1, 1, 0.35)
          placeholderText: root.authenticatingPassword ? "…" : "Password"
        }
        Text { anchors.right: parent.right; anchors.rightMargin: 6 * root.s; anchors.verticalCenter: parent.verticalCenter; text: String.fromCodePoint(0xf0208); color: root.soft; font.family: root.mono; font.pixelSize: 11 * root.s }
      }
      Rectangle {
        anchors.right: parent.right
        width: 24 * root.s; height: parent.height; radius: 2 * root.s
        color: Qt.rgba(0.25, 0.25, 0.26, 0.85)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
        Text { anchors.centerIn: parent; text: "→"; color: root.soft; font.family: root.mono; font.pixelSize: 11 * root.s }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.submitPassword(root.passwordText) }
      }
    }
    Text {
      anchors.horizontalCenter: face.horizontalCenter
      anchors.top: face.bottom; anchors.topMargin: 4 * root.s
      visible: root.failureMessage.length > 0
      text: root.failureMessage
      color: root.soft; font.family: root.mono; font.pixelSize: 10 * root.s
    }

    // что играет
    Row {
      visible: !!root.player && root.failureMessage.length === 0
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.height * 0.585 - height / 2
      spacing: 12 * root.s
      Text {
        width: 150 * root.s; elide: Text.ElideRight
        text: root.player ? String(root.player.trackTitle || root.player.identity || "") : ""
        color: root.soft; font.family: root.mono; font.pixelSize: 10 * root.s
      }
      Text {
        text: root.player && root.player.isPlaying ? "⏸" : "⏵"
        color: root.soft; font.pixelSize: 13 * root.s
        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.togglePlaying() }
      }
    }

    // Sleep / Switch User
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.height * 0.69 - 16 * root.s
      spacing: 46 * root.s
      Repeater {
        model: [{ g: 0xf04b2, t: "Sleep" }, { g: 0xf0019, t: "Switch User" }]
        Column {
          required property var modelData
          required property int index
          spacing: 6 * root.s
          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 30 * root.s; height: width; radius: width / 2
            color: "transparent"; border.width: 2 * root.s; border.color: root.soft
            Text { anchors.centerIn: parent; text: String.fromCodePoint(modelData.g); color: root.soft; font.family: root.mono; font.pixelSize: 14 * root.s }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (index === 0) Quickshell.execDetached(["systemctl", "suspend"]) }
          }
          Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; color: root.soft; font.family: root.mono; font.pixelSize: 10 * root.s }
        }
      }
    }
  }

  SequentialAnimation {
    id: shakeAnim
    NumberAnimation { target: face; property: "shake"; from: 0; to: -10; duration: 55 }
    NumberAnimation { target: face; property: "shake"; to: 10; duration: 75 }
    NumberAnimation { target: face; property: "shake"; to: -6; duration: 65 }
    NumberAnimation { target: face; property: "shake"; to: 0; duration: 55 }
  }
  Connections {
    target: root
    function onFailedAttemptsChanged() { if (root.failedAttempts > 0) shakeAnim.restart() }
  }
}
