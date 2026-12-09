import QtQuick
import Quickshell
import qs.Commons as Commons

// Mono (райс Mono, по мотивам стола agridyne/dotfiles-dt — своё; пароль и PAM — стоковые Omarchy): стоп-кадр обоев
// (у видео-обоев — 0r-still.jpg рядом с ними, иначе картинка как есть) под затемнением; слева внизу — его двоичные
// часы BCD (ЧЧ ММ СС × 8 4 2 1) и время цифрами; справа — HUD «BUNKER_LINK : LOCKED [ X ]», «UNIT_ID : имя»; по центру
// внизу — остров со стальными полосами и строкой «ACCESS_CODE : ••••▮». Неверный пароль — «ACCESS_DENIED // N» и тряска.
DesignBase {
  id: root
  field: pw

  readonly property string mono: Qt.fontFamilies().indexOf("JetBrainsMono Nerd Font") !== -1 ? "JetBrainsMono Nerd Font" : root.font
  readonly property real s: Math.min(1.5, height / 1080)
  readonly property color ink: "#f2f2f3"
  readonly property color dimInk: Qt.rgba(0.95, 0.95, 0.95, 0.5)
  readonly property bool video: /\.(mp4|m4v|mov|webm|mkv|avi|gif)$/i.test(root.backgroundPath)
  readonly property string still: video ? root.backgroundPath.replace(/[^\/]+$/, "0r-still.jpg") : root.backgroundPath

  property date now: new Date()
  Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.now = new Date() }
  readonly property var digits: {
    var t = Qt.formatTime(now, "HHmmss")
    return [0, 1, 2, 3, 4, 5].map(function(i) { return Number(t.charAt(i)) })
  }

  Rectangle { anchors.fill: parent; color: "#141416" }
  // у чужих видео-обоев стоп-кадра рядом нет — тогда стоп-кадр темы Mono
  readonly property string fallback: Quickshell.env("HOME") + "/.config/omarchy/themes/mono-dark/backgrounds/0r-still.jpg"
  property bool useFallback: false
  onStillChanged: useFallback = false
  Image {
    anchors.fill: parent
    source: !root.loadBackground ? "" : root.useFallback || root.still === "" ? "file://" + root.fallback : "file://" + root.still
    onStatusChanged: if (status === Image.Error && !root.useFallback) root.useFallback = true
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    sourceSize.width: width
    sourceSize.height: height
  }
  Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.45) }

  property real ui_: 0
  NumberAnimation on ui_ { from: 0; to: 1; duration: root.reduceMotion ? 0 : 600; easing.type: Easing.OutCubic; running: true }

  // двоичные часы и время
  Column {
    x: 70 * root.s
    anchors.bottom: parent.bottom; anchors.bottomMargin: 80 * root.s
    spacing: 16 * root.s
    opacity: root.ui_
    Grid {
      id: bcd
      readonly property real d: 34 * root.s
      columns: 6
      spacing: 6 * root.s
      Repeater {
        model: 24
        Rectangle {
          required property int index
          readonly property bool lit: (root.digits[index % 6] >> (3 - Math.floor(index / 6))) & 1
          width: bcd.d; height: bcd.d; radius: bcd.d / 2
          color: lit ? "#e6e6e7" : Qt.rgba(0.62, 0.62, 0.63, 0.45)
          Behavior on color { ColorAnimation { duration: 220 } }
        }
      }
    }
    Text {
      text: Qt.formatTime(root.now, root.clock24 ? "HH:mm" : "hh:mm AP") + (root.showDate ? "   //   " + Qt.formatDate(root.now, "yyyy.MM.dd") : "")
      color: root.ink; font.family: root.mono; font.pixelSize: 18 * root.s
    }
  }

  // HUD справа сверху
  Column {
    anchors.right: parent.right; anchors.rightMargin: 70 * root.s
    y: 90 * root.s
    spacing: 4 * root.s
    opacity: root.ui_
    Text { text: "BUNKER_LINK : LOCKED [ X ]"; color: root.ink; font.family: root.mono; font.pixelSize: 15 * root.s; font.bold: true }
    Text { text: "UNIT_ID     : " + root.userName.toUpperCase(); color: root.ink; font.family: root.mono; font.pixelSize: 14 * root.s }
    Text { text: "STATUS      : " + (root.authenticatingPassword ? "VERIFYING..." : "AWAITING_ACCESS"); color: root.dimInk; font.family: root.mono; font.pixelSize: 14 * root.s }
  }

  // остров пароля
  Item {
    id: face
    property real shake: 0
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.horizontalCenterOffset: shake * root.s
    anchors.bottom: parent.bottom; anchors.bottomMargin: 120 * root.s
    width: 460 * root.s; height: 52 * root.s
    opacity: root.ui_
    Rectangle { width: parent.width; height: 3 * root.s; color: "#1f4163" }
    Rectangle { y: parent.height - 3 * root.s; width: parent.width; height: 3 * root.s; color: "#1f4163" }
    Rectangle {
      y: 4 * root.s; width: parent.width; height: parent.height - 8 * root.s; radius: 4
      color: Qt.rgba(0.118, 0.118, 0.125, 0.94)
      border.width: 1; border.color: root.failureMessage.length > 0 ? root.ink : Qt.rgba(1, 1, 1, 0.1)
    }
    Text {
      id: label
      x: 18 * root.s; anchors.verticalCenter: parent.verticalCenter
      text: root.failureMessage.length > 0 ? "ACCESS_DENIED // " + root.failedAttempts + " :" : "ACCESS_CODE :"
      color: root.ink; font.family: root.mono; font.pixelSize: 14 * root.s
    }
    PasswordField {
      id: pw
      host: root
      anchors { left: label.right; leftMargin: 12 * root.s; right: parent.right; rightMargin: 18 * root.s; top: parent.top; bottom: parent.bottom }
      bare: true
      fieldWidth: width
      fieldHeight: height
      fieldFontSize: 14 * root.s
      dotFontSize: 14 * root.s
      dotLetterSpacing: 3 * root.s
      textAlignment: TextInput.AlignLeft
      fontFamily: root.mono
      textColor: root.ink
      placeholderColor: root.dimInk
      placeholderText: root.authenticatingPassword ? "..." : "_"
    }
  }
  Text {
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: face.bottom; anchors.topMargin: 14 * root.s
    opacity: root.ui_
    text: "[ ALL SYSTEMS LOCKED ]"
    color: root.dimInk; font.family: root.mono; font.pixelSize: 12 * root.s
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
