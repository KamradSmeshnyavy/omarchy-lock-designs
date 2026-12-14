import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "wired"

// Экран блокировки райса Wired (по мотивам erdajt/hyprdots; лицензии нет, код и арт свои): на весь экран — ASCII-
// анимация своего персонажа (портрет оператора из темы, 1-operator.cells.json) в цветах палитры; сверху панель
// «local time — [ synced ]» с блочными часами в rose и датой; внизу по центру окно «session sealed — [ locked ]»
// с блочной надписью WIRED, «operator // <пользователь>», полем «>» и подсказками; неверный пароль — «access denied»
// в love и тряска. Без темы Wired — обои Omarchy под затемнением. Цвета — роли wired.json, иначе цвета темы.
DesignBase {
  id: root
  field: pw

  readonly property string font: "CaskaydiaCove Nerd Font"
  readonly property real s: Math.max(0.6, Math.min(width / 1920, height / 1080) * 1.6)
  readonly property string themeDir: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme"

  property var roles: ({})
  FileView {
    path: root.themeDir + "/wired.json"
    printErrors: false
    onLoaded: { try { root.roles = JSON.parse(text()).roles || {} } catch (e) { root.roles = {} } }
  }
  function role(n) {
    if (roles[n]) return roles[n]
    var C = Commons.Color
    var fb = { base: C.background, text: C.foreground, subtle: C.foreground, muted: C.foreground, love: C.urgent,
               rose: C.accent, iris: C.accent, gold: C.accent, surface: C.background, overlay: C.background,
               highlight_med: C.foreground }
    return fb[n] || C.foreground
  }
  function alpha(c, a) { var q = Qt.color(c); return Qt.rgba(q.r, q.g, q.b, a) }

  // фон: без темы Wired — обои Omarchy
  Rectangle { anchors.fill: parent; color: root.role("base") }
  Image {
    anchors.fill: parent
    visible: !ascii.visible
    source: root.loadBackground && root.backgroundPath ? "file://" + root.backgroundPath : ""
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    opacity: 0.45
  }
  AsciiLayer {
    id: ascii
    anchors.fill: parent
    background: ""
    metaOverride: root.themeDir + "/backgrounds/1-operator.cells.json"
    screenData: null
    opacity: 0.85
  }

  // ── блочные символы 5×7 ──
  readonly property var glyphs: ({
    "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"], "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
    "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"], "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
    "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"], "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
    "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"], "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
    "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"], "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
    ":": ["00000", "00100", "00100", "00000", "00100", "00100", "00000"],
    "W": ["10001", "10001", "10001", "10101", "10101", "10101", "01010"], "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"], "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "D": ["11100", "10010", "10001", "10001", "10001", "10010", "11100"]
  })
  component Blocks: Row {
    id: bt
    property string text
    property real cell: 8
    property color tint
    spacing: cell
    Repeater {
      model: bt.text.split("")
      delegate: Grid {
        required property string modelData
        readonly property var g: root.glyphs[modelData] || root.glyphs["0"]
        columns: 5
        Repeater {
          model: 35
          delegate: Rectangle {
            required property int index
            width: bt.cell; height: bt.cell
            color: g[Math.floor(index / 5)].charAt(index % 5) === "1" ? bt.tint : "transparent"
          }
        }
      }
    }
  }
  // рамка-окно с подписью в верхней кромке и тегом справа
  component Frame: Rectangle {
    id: fr
    property string title
    property string tag
    property color tagColor: root.role("love")
    color: root.alpha(root.role("base"), 0.92)
    border.width: 1; border.color: root.role("iris")
    radius: 2
    Rectangle {
      x: 14 * root.s; y: -8 * root.s; height: 16 * root.s; width: ttl.implicitWidth + 12 * root.s
      color: root.role("base")
      Text { id: ttl; anchors.centerIn: parent; text: fr.title; color: root.role("subtle"); font.family: root.font; font.pixelSize: 11 * root.s }
    }
    Rectangle {
      anchors.right: parent.right; anchors.rightMargin: 14 * root.s; y: -8 * root.s; height: 16 * root.s; width: tg.implicitWidth + 12 * root.s
      color: root.role("base")
      Text { id: tg; anchors.centerIn: parent; text: fr.tag; color: fr.tagColor; font.family: root.font; font.pixelSize: 11 * root.s }
    }
  }

  property date now: new Date()
  Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

  // ── часы ──
  Frame {
    id: clockBox
    anchors.horizontalCenter: parent.horizontalCenter
    y: 30 * root.s
    width: clockCol.width + 48 * root.s; height: clockCol.height + 34 * root.s
    title: "local time"; tag: "[ synced ]"; tagColor: root.role("foam")
    Column {
      id: clockCol
      anchors.centerIn: parent
      anchors.verticalCenterOffset: 4 * root.s
      spacing: 10 * root.s
      Blocks {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.clock24 ? Qt.formatTime(root.now, "HH:mm") : Qt.formatTime(root.now, "hh:mm")
        cell: 7 * root.s
        tint: root.role("rose")
      }
      Text {
        visible: root.showDate
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(root.now, "dddd, dd MMMM yyyy").toLowerCase()
        color: root.role("subtle"); font.family: root.font; font.pixelSize: 10 * root.s
      }
    }
  }

  // ── окно входа ──
  Frame {
    id: gate
    property real shake: 0
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.horizontalCenterOffset: shake * root.s
    y: parent.height * 0.62
    width: 380 * root.s; height: 132 * root.s
    title: "session sealed"; tag: "[ locked ]"
    MouseArea { anchors.fill: parent; onClicked: root.forcePasswordFocus() }

    Blocks {
      x: 18 * root.s; y: 22 * root.s
      text: "WIRED"
      cell: 3.2 * root.s
      tint: root.role("text")
    }
    Column {
      x: 128 * root.s; y: 22 * root.s
      spacing: 3 * root.s
      Text {
        text: "operator // " + root.userName
        color: root.role("text"); font.family: root.font; font.pixelSize: 10 * root.s
      }
      Text {
        text: root.failureMessage.length > 0 ? "access denied :: try again" : "node 00 :: identify yourself"
        color: root.failureMessage.length > 0 ? root.role("love") : root.role("gold")
        font.family: root.font; font.pixelSize: 10 * root.s
      }
    }
    Rectangle {
      x: 18 * root.s; y: 66 * root.s
      width: parent.width - 36 * root.s; height: 26 * root.s
      color: root.role("surface")
      border.width: 1
      border.color: root.failureMessage.length > 0 ? root.role("love") : root.role("highlight_med")
      Text {
        x: 8 * root.s; anchors.verticalCenter: parent.verticalCenter
        text: ">"; color: root.role("rose"); font.family: root.font; font.pixelSize: 11 * root.s
      }
      PasswordField {
        id: pw
        host: root
        // PasswordField сам сдвигает ввод на 18 px и на место под значок отпечатка (с обеих сторон, хотя значок справа) —
        // слева это вычитаем, чтобы точки шли сразу за «>»
        anchors { fill: parent; leftMargin: 18 * root.s - 18 - pw.fingerprintReserve; rightMargin: 8 * root.s }
        bare: true
        fieldWidth: width
        fieldHeight: height
        fieldFontSize: 11 * root.s
        dotFontSize: 11 * root.s
        dotLetterSpacing: 2 * root.s
        textAlignment: TextInput.AlignLeft
        fontFamily: root.font
        textColor: root.role("text")
        placeholderColor: root.role("muted")
        placeholderText: root.authenticatingPassword ? "connecting…" : ""
      }
    }
    Text {
      anchors.right: parent.right; anchors.rightMargin: 18 * root.s
      y: parent.height - 24 * root.s
      text: "enter connect   esc clear"
      color: root.role("muted"); font.family: root.font; font.pixelSize: 9 * root.s
    }
  }

  SequentialAnimation {
    id: shakeAnim
    NumberAnimation { target: gate; property: "shake"; from: 0; to: -10; duration: 55 }
    NumberAnimation { target: gate; property: "shake"; to: 10; duration: 75 }
    NumberAnimation { target: gate; property: "shake"; to: -6; duration: 65 }
    NumberAnimation { target: gate; property: "shake"; to: 0; duration: 55 }
  }
  Connections {
    target: root
    function onFailedAttemptsChanged() { if (root.failedAttempts > 0) shakeAnim.restart() }
  }
}
