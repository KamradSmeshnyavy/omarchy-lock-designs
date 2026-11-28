import QtQuick
import Quickshell
import qs.Commons as Commons

// Quest (райс Quest, свой): титульный экран ролевой игры. Обои притемнены; сверху крупно «QUEST» с жёсткой тенью,
// под ним мигает «CONTINUE?»; по центру окно-диалог «ЗАГРУЗИТЬ СОХРАНЕНИЕ» с рукой-курсором и полем пароля
// («заклинание»), маска — сердечки; при неверном пароле окно трясётся, рамка краснеет и пишет «НЕВЕРНОЕ ЗАКЛИНАНИЕ
// −1 HP». Внизу окно со временем, днём года и героем между факелами. Пароль и PAM — стоковые Omarchy.
DesignBase {
  id: root
  field: pw
  QuestPal { id: qp }

  readonly property real s: Math.max(1, Math.round(height / 1080 * 2) / 2)   // кратно 0.5 — пиксели ровные
  readonly property bool failed: root.failureMessage.length > 0

  Wallpaper { anchors.fill: parent; host: root; blur: 0 }
  Rectangle { anchors.fill: parent; color: qp.ink; opacity: 0.55 }

  property real ui_: 0
  NumberAnimation on ui_ { from: 0; to: 1; duration: root.reduceMotion ? 0 : 900; easing.type: Easing.Linear; running: true }
  property bool blink: true
  Timer { interval: 600; repeat: true; running: true; onTriggered: root.blink = !root.blink }

  // ── заголовок ──
  Column {
    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height * 0.16
    spacing: 28 * root.s
    opacity: Math.min(1, root.ui_ * 2)
    Item {
      anchors.horizontalCenter: parent.horizontalCenter
      width: title.implicitWidth; height: title.implicitHeight
      Text { x: 6 * root.s; y: 6 * root.s; text: title.text; color: qp.ink; font: title.font }
      Text { id: title; text: "QUEST"; color: qp.hi; font.family: qp.font(64); font.pixelSize: qp.size(64) * root.s }
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: "CONTINUE?"
      opacity: root.blink ? 1 : 0.15
      color: qp.text
      font.family: qp.font(16); font.pixelSize: qp.size(16) * root.s
    }
  }

  // ── окно сохранения с полем пароля ──
  QuestWin {
    id: box
    pal: qp
    width: 560 * root.s; height: 146 * root.s
    anchors.centerIn: parent
    anchors.verticalCenterOffset: 40 * root.s
    anchors.horizontalCenterOffset: shake * root.s
    property real shake: 0
    lit: false
    transform: Scale { origin.y: box.height / 2; yScale: Math.max(0, Math.min(1, root.ui_ * 3 - 1)) }
    Rectangle { visible: root.failed; anchors.fill: parent; anchors.margins: -3; color: "transparent"; border.width: 3; border.color: qp.red; radius: qp.radius; antialiasing: false }

    Column {
      anchors.fill: parent
      spacing: 18 * root.s
      Row {
        spacing: 14 * root.s
        Image { source: qp.sprite("hand"); smooth: false; width: 18 * root.s; height: 12 * root.s; anchors.verticalCenter: parent.verticalCenter; x: 0 }
        Text {
          text: root.failed ? "НЕВЕРНОЕ ЗАКЛИНАНИЕ  −1 HP" : root.authenticatingPassword ? "ЗАГРУЗКА…" : "ЗАГРУЗИТЬ СОХРАНЕНИЕ"
          color: root.failed ? qp.red : qp.hi
          font.family: qp.font(8); font.pixelSize: qp.size(8) * root.s
          anchors.verticalCenter: parent.verticalCenter
        }
      }
      Text {
        text: "СЛОТ 1  ·  " + root.userName.toUpperCase()
        color: qp.dim
        font.family: qp.font(8); font.pixelSize: qp.size(8) * root.s
      }
      Rectangle {
        width: parent.width; height: 50 * root.s
        color: qp.alpha(qp.ink, 0.5); border.width: 2; border.color: qp.frame2; antialiasing: false
        PasswordField {
          id: pw
          host: root
          anchors { fill: parent; leftMargin: 16 * root.s; rightMargin: 16 * root.s }
          bare: true
          fieldWidth: parent.width - 32 * root.s
          fieldHeight: parent.height
          fieldFontSize: 18 * root.s
          dotFontSize: 18 * root.s
          dotLetterSpacing: 4 * root.s
          maskCharacter: "♥"
          textAlignment: TextInput.AlignLeft
          fontFamily: qp.body
          textColor: qp.red
          placeholderColor: qp.alpha(qp.text, 0.45)
          placeholderText: "заклинание…"
        }
      }
    }
  }

  // ── низ: время и герой ──
  QuestWin {
    id: foot
    pal: qp
    width: 560 * root.s; height: 86 * root.s
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 70 * root.s
    transform: Scale { origin.y: foot.height / 2; yScale: Math.max(0, Math.min(1, root.ui_ * 3 - 1.6)) }
    Row {
      anchors.verticalCenter: parent.verticalCenter
      spacing: 18 * root.s
      Image { source: qp.sprite("torch"); smooth: false; width: 15 * root.s; height: 27 * root.s; anchors.verticalCenter: parent.verticalCenter }
      Image { source: qp.sprite("hero"); smooth: false; width: 48 * root.s; height: 48 * root.s; anchors.verticalCenter: parent.verticalCenter }
      Image { source: qp.sprite("torch"); smooth: false; width: 15 * root.s; height: 27 * root.s; anchors.verticalCenter: parent.verticalCenter }
    }
    Column {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: 10 * root.s
      Text { anchors.right: parent.right; text: root.time; color: qp.text; font.family: qp.font(16); font.pixelSize: qp.size(16) * root.s }
      Text {
        anchors.right: parent.right
        text: "ДЕНЬ " + Math.floor((root.now - new Date(root.now.getFullYear(), 0, 0)) / 86400000) + " · " + ["ВС", "ПН", "ВТ", "СР", "ЧТ", "ПТ", "СБ"][root.now.getDay()]
        color: qp.dim; font.family: qp.font(8); font.pixelSize: qp.size(8) * root.s
      }
    }
  }

  SequentialAnimation {
    id: shakeAnim
    NumberAnimation { target: box; property: "shake"; from: 0; to: -12; duration: 50 }
    NumberAnimation { target: box; property: "shake"; to: 12; duration: 70 }
    NumberAnimation { target: box; property: "shake"; to: -6; duration: 60 }
    NumberAnimation { target: box; property: "shake"; to: 0; duration: 50 }
  }
  Connections {
    target: root
    function onFailedAttemptsChanged() { if (root.failedAttempts > 0) shakeAnim.restart() }
  }
}
