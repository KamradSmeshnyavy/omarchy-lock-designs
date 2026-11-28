import QtQuick
import Quickshell
import qs.Commons as Commons

// Handheld (райс Handheld, свой): экран загрузки карманной консоли. Фон экрана во весь лок, сетка LCD; сверху съезжает
// логотип «Handheld®» и останавливается посередине (как при включении), под ним — «PRESS START», часы и окно
// пароля «ВВЕДИТЕ КОД» в рамке, маска — квадраты ■. Неверный код — окно мигает перевёрнутым и «ОШИБКА — ПОВТОРИТЕ».
// Пароль и PAM — стоковые Omarchy.
DesignBase {
  id: root
  field: pw
  HhPal { id: hp }
  readonly property real s: Math.max(1, Math.round(height / 1080 * 2) / 2)
  readonly property bool failed: root.failureMessage.length > 0

  Rectangle { anchors.fill: parent; color: hp.bg }
  HhGrid { anchors.fill: parent; pal: hp; step: Math.round(4 * root.s); gridAlpha: 0.06 }

  // логотип съезжает сверху
  property real drop: 0
  NumberAnimation on drop { from: 0; to: 1; duration: root.reduceMotion ? 0 : 1600; easing.type: Easing.Linear; running: true }
  Text {
    id: logo
    anchors.horizontalCenter: parent.horizontalCenter
    y: -height + (parent.height * 0.26 + height) * Math.round(root.drop * 20) / 20
    text: "Handheld®"
    color: hp.ink
    font.family: hp.title; font.pixelSize: 40 * root.s; font.italic: true
  }
  property bool blink: true
  Timer { interval: 600; repeat: true; running: true; onTriggered: root.blink = !root.blink }

  Column {
    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height * 0.26 + logo.height + 40 * root.s
    spacing: 22 * root.s
    visible: root.drop >= 1
    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "PRESS START"; opacity: root.blink ? 1 : 0; color: hp.ink; font.family: hp.title; font.pixelSize: 16 * root.s }
    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.time; color: hp.ink; font.family: hp.title; font.pixelSize: 32 * root.s }
    HhBox {
      id: box
      pal: hp
      width: 460 * root.s; height: 120 * root.s
      anchors.horizontalCenter: parent.horizontalCenter
      thick: 3; shadow: Math.round(6 * root.s)
      title: root.failed ? "ОШИБКА — ПОВТОРИТЕ" : root.authenticatingPassword ? "ПРОВЕРКА…" : "ВВЕДИТЕ КОД · " + root.userName.toUpperCase()
      lit: root.failed && root.blink
      PasswordField {
        id: pw
        host: root
        anchors.fill: parent
        bare: true
        fieldWidth: parent.width
        fieldHeight: parent.height
        fieldFontSize: 18 * root.s
        dotFontSize: 18 * root.s
        dotLetterSpacing: 6 * root.s
        maskCharacter: "■"
        textAlignment: TextInput.AlignHCenter
        fontFamily: hp.mono
        textColor: hp.ink
        placeholderColor: hp.mid
        placeholderText: "_ _ _ _"
      }
    }
  }
}
