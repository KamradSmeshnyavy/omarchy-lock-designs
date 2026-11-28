import QtQuick
import Quickshell
import qs.Commons as Commons

// Cozy Room (райс Cozy Room, свой): в комнате гаснет свет. Обои почти в темноте, по центру — тёплое пятно лампы
// (свет медленно «дышит»), лампа ×6 и под ней записка (RoomNote) с часами, датой, «кто дома? — имя» и полем пароля
// («ключ») по линейке; маска — точки. Неверный пароль — записка дрожит, «не тот ключ» красным.
// Пароль и PAM — стоковые Omarchy.
DesignBase {
  id: root
  field: pw
  RoomPal { id: rp }
  readonly property real s: Math.max(1, Math.round(height / 1080 * 2) / 2)
  readonly property bool failed: root.failureMessage.length > 0

  Wallpaper { anchors.fill: parent; host: root; blur: 0 }
  Rectangle { anchors.fill: parent; color: rp.ink; opacity: 0.86 }

  // свет лампы
  Rectangle {
    id: glow
    width: 760 * root.s; height: width; radius: width / 2
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -20 * root.s
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: "transparent" }
      GradientStop { position: 0.5; color: rp.alpha(rp.lamp, 0.22) }
      GradientStop { position: 1; color: "transparent" }
    }
    SequentialAnimation on opacity {
      running: !root.reduceMotion; loops: Animation.Infinite
      NumberAnimation { to: 0.75; duration: 2600; easing.type: Easing.InOutSine }
      NumberAnimation { to: 1; duration: 2600; easing.type: Easing.InOutSine }
    }
  }
  Rectangle {
    width: 520 * root.s; height: width; radius: width / 2
    anchors.centerIn: glow
    color: rp.alpha(rp.lamp, 0.1)
  }

  property real ui_: 0
  NumberAnimation on ui_ { from: 0; to: 1; duration: root.reduceMotion ? 0 : 900; easing.type: Easing.OutCubic; running: true }

  Image {
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: note.top; anchors.bottomMargin: 14 * root.s
    source: rp.sprite("lamp"); smooth: false
    width: sourceSize.width * 8 * root.s; height: sourceSize.height * 8 * root.s
    opacity: root.ui_
  }

  RoomNote {
    id: note
    pal: rp
    tilt: -1.5
    width: 440 * root.s; height: 300 * root.s
    anchors.centerIn: parent
    anchors.verticalCenterOffset: 60 * root.s
    anchors.horizontalCenterOffset: shake * root.s
    property real shake: 0
    opacity: root.ui_
    pad: 24 * root.s

    Column {
      anchors.fill: parent
      spacing: 10 * root.s
      Text { text: root.time; color: rp.paperink; font.family: rp.font; font.pixelSize: 56 * root.s; font.bold: true }
      Text {
        text: ["воскресенье", "понедельник", "вторник", "среда", "четверг", "пятница", "суббота"][root.now.getDay()] + ", " + Qt.formatDate(root.now, "d.MM")
        color: rp.alpha(rp.paperink, 0.6); font.family: rp.font; font.pixelSize: 18 * root.s
      }
      Item { width: 1; height: 6 * root.s }
      Text { text: "кто дома? — " + root.userName; color: rp.paperink; font.family: rp.font; font.pixelSize: 20 * root.s }
      Item {
        width: parent.width; height: 44 * root.s
        PasswordField {
          id: pw
          host: root
          anchors.fill: parent
          bare: true
          fieldWidth: parent.width
          fieldHeight: parent.height
          fieldFontSize: 20 * root.s
          dotFontSize: 20 * root.s
          dotLetterSpacing: 4 * root.s
          maskCharacter: "•"
          textAlignment: TextInput.AlignLeft
          fontFamily: rp.font
          textColor: rp.paperink
          placeholderColor: rp.alpha(rp.paperink, 0.4)
          placeholderText: root.authenticatingPassword ? "проверяю…" : "ключ от двери…"
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.failed ? rp.red : rp.alpha(rp.paperink, 0.4) }
      }
      Text { visible: root.failed; text: "не тот ключ"; color: rp.red; font.family: rp.font; font.pixelSize: 17 * root.s; font.italic: true }
    }
  }

  SequentialAnimation {
    id: shakeAnim
    NumberAnimation { target: note; property: "shake"; from: 0; to: -9; duration: 50 }
    NumberAnimation { target: note; property: "shake"; to: 9; duration: 70 }
    NumberAnimation { target: note; property: "shake"; to: -5; duration: 60 }
    NumberAnimation { target: note; property: "shake"; to: 0; duration: 50 }
  }
  Connections {
    target: root
    function onFailedAttemptsChanged() { if (root.failedAttempts > 0) shakeAnim.restart() }
  }
}
