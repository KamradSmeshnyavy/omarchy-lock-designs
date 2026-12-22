import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "hex"

// Экран блокировки райса HEX — «ACCESS TERMINAL»: дождь шестнадцатеричных цифр, сверху строка статуса (раскладка, Caps
// Lock, батарея), по центру окно терминала: часы из цифр, приглашение getty «Arch Linux … (tty1)», «<машина> login:» и
// «Password:» со звёздочками. Время «расшифровывается» при показе и на каждой смене минуты. Неверный пароль — вместо
// часов мигает DENIED со сдвинутыми строками, окно дёргается, ниже «Login incorrect» и счётчик попыток.
// Дождь стоит, если минуту никто не трогал клавиш и мыши, и при reduceMotion.
DesignBase {
  id: root
  field: pw

  HxPal { id: pal }
  readonly property real s: Math.max(0.8, Math.min(width / 1440, height / 900))
  readonly property int fs: Math.round(pal.size * s)
  readonly property int rh: fs + Math.round(6 * s)
  readonly property bool denied: denyFor.running
  readonly property bool failed: failureMessage.length > 0

  component T: Text {
    color: pal.fg
    font.family: pal.font; font.pixelSize: root.fs
    textFormat: Text.PlainText
  }
  TextMetrics { id: ch; font.family: pal.font; font.pixelSize: root.fs; text: "0000000000" }
  readonly property real cw: ch.advanceWidth / 10

  // ── фон ──
  property bool awake: true
  Timer { id: sleepy; interval: 60000; running: true; onTriggered: root.awake = false }
  Connections {
    target: root
    function onWakeRequested() { root.awake = true; sleepy.restart() }
  }
  HxRain { anchors.fill: parent; pal: pal; moving: root.awake && !root.reduceMotion && root.visible }
  Rectangle { anchors.fill: parent; color: pal.alpha(pal.bg, 0.45 + 0.45 * root.wallpaperDim) }

  // ── раскладка и Caps Lock: от них зависит, что за пароль набирается ──
  property string layout: ""
  property bool caps: false
  Process {
    id: keys
    command: ["hyprctl", "devices", "-j"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var k = JSON.parse(text).keyboards, m = k.find(x => x.main) || k[0]
          root.layout = String(m.active_keymap || "").slice(0, 2).toLowerCase()
          root.caps = k.some(x => x.capsLock)
        } catch (e) { root.layout = "" }
      }
    }
  }
  Timer { id: askKeys; interval: 250; onTriggered: keys.running = true }
  onPasswordTextChanged: if (!askKeys.running) askKeys.start()
  Connections {
    target: Hyprland
    function onRawEvent(e) { if (e.name === "activelayout") askKeys.restart() }
  }

  FileView { id: release; path: "/proc/sys/kernel/osrelease"; printErrors: false }
  FileView { id: hostFile; path: "/proc/sys/kernel/hostname"; printErrors: false }
  readonly property string host: hostFile.text().trim() || "localhost"
  readonly property var since: new Date()

  // ── строка статуса ──
  Rectangle {
    width: parent.width; height: root.rh + 4
    color: pal.panel
    Row {
      x: root.cw; anchors.verticalCenter: parent.verticalCenter
      spacing: root.cw
      Rectangle { width: tag.width + root.cw * 2; height: root.rh; color: root.denied ? pal.alert : pal.accent; T { id: tag; anchors.centerIn: parent; text: "hex"; color: pal.bg; font.bold: true } }
      T { anchors.verticalCenter: parent.verticalCenter; text: "locked " + Qt.formatTime(root.since, "HH:mm"); color: pal.dim }
    }
    Row {
      anchors { right: parent.right; rightMargin: root.cw; verticalCenter: parent.verticalCenter }
      T { visible: root.caps; text: "CAPS LOCK"; color: pal.warn; font.bold: true }
      T { visible: root.caps; text: " │ "; color: pal.line }
      T { visible: root.layout !== ""; text: "kbd "; color: pal.dim }
      T { visible: root.layout !== ""; text: root.layout; color: root.layout === "en" ? pal.fg : pal.warn }
      T { visible: root.layout !== "" && UPower.displayDevice.isLaptopBattery; text: " │ "; color: pal.line }
      T { visible: UPower.displayDevice.isLaptopBattery; text: "bat "; color: pal.dim }
      T { visible: UPower.displayDevice.isLaptopBattery; text: Math.round(UPower.displayDevice.percentage * 100) + "%"; color: UPower.displayDevice.percentage < 0.15 ? pal.alert : pal.fg }
    }
  }

  // ── буквы 5×7, клетка — две цифры ──
  readonly property var glyphs: ({
    "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"], "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
    "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"], "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
    "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"], "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
    "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"], "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
    "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"], "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
    ":": ["0", "1", "0", "0", "0", "1", "0"], " ": ["00", "00", "00", "00", "00", "00", "00"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"], "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "N": ["10001", "11001", "10101", "10101", "10011", "10001", "10001"], "I": ["111", "010", "010", "010", "010", "010", "111"],
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"], "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
    "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"]
  })
  readonly property string big: denied ? "DENIED" : time
  property real clear: 1       // 0…1 — ход расшифровки часов
  property int tick: 0         // кадр помех, пока они идут
  NumberAnimation { id: clearing; target: root; property: "clear"; from: 0; to: 1; duration: 650 }
  function decrypt() { if (pal.decode === "off" || reduceMotion) clear = 1; else clearing.restart() }
  readonly property string minute: Qt.formatTime(now, "HH:mm")
  onMinuteChanged: decrypt()
  Timer { interval: 40; repeat: true; running: root.clear < 1 || root.denied; onTriggered: root.tick++ }
  function pair() { return ("0" + Math.floor(Math.random() * 256).toString(16)).slice(-2) }

  // ── окно терминала ──
  Rectangle {
    id: gate
    property real shake: 0
    x: Math.round((parent.width - width) / 2 + shake * root.s)
    y: Math.round((parent.height - height) / 2)
    width: Math.round(root.cw * 76); height: body.height + root.rh * 3
    color: pal.alpha(pal.bg, 0.94)
    border { width: 1; color: root.denied || root.failed ? pal.alert : pal.accent }
    MouseArea { anchors.fill: parent; onClicked: { root.wakeRequested(); root.forcePasswordFocus() } }
    component Label: Rectangle {
      property alias text: lt.text
      property alias ink: lt.color
      y: -height / 2; width: lt.width + root.cw * 2; height: root.rh
      color: pal.bg
      T { id: lt; anchors.centerIn: parent }
    }
    Label { x: root.cw * 2; text: root.denied ? "ACCESS DENIED" : "ACCESS TERMINAL"; ink: root.denied ? pal.alert : pal.bright }
    Label { anchors { right: parent.right; rightMargin: root.cw * 2 } text: "tty1"; ink: pal.dim }

    Column {
      id: body
      x: root.cw * 3; y: root.rh * 1.5
      width: parent.width - root.cw * 6
      Column {
        anchors.horizontalCenter: parent.horizontalCenter
        Repeater {
          model: 7
          Item {
            id: line
            required property int index
            // строка клеток «0101…»; недорасшифрованная часть — случайная
            readonly property string bits: {
              var n = root.tick, src = Array.from(root.big).map(c => (root.glyphs[c] || root.glyphs[" "])[index]).join("0")
              if (root.clear >= 1) return src
              var lead = Math.floor(root.clear * (src.length + 6)) - 6, out = ""
              for (var i = 0; i < src.length; i++) out += i <= lead ? src[i] : i < lead + 6 && Math.random() < 0.5 ? "1" : "0"
              return out
            }
            readonly property color ink: root.denied ? pal.alert : pal.accent
            width: bits.length * root.cw * 2; height: root.rh
            Item {
              // сбой: строки разъезжаются
              x: root.denied && !root.reduceMotion && (root.tick * 7 + line.index * 13) % 5 < 2 ? ((root.tick * 31 + line.index * 17) % 9 - 4) * root.cw : 0
              Repeater {
                model: line.bits.length
                Rectangle {
                  required property int index
                  visible: line.bits[index] === "1"
                  x: index * root.cw * 2; width: root.cw * 2; height: root.rh
                  color: pal.alpha(line.ink, 0.28)
                }
              }
              T {
                height: root.rh; verticalAlignment: Text.AlignVCenter
                text: { var n = root.now, m = root.tick; return Array.from(line.bits).map(b => b === "1" ? root.pair() : "  ").join("") }
                color: line.ink; font.bold: true
              }
            }
          }
        }
      }
      Item { width: 1; height: root.rh * 0.75 }
      T { visible: root.showDate; anchors.horizontalCenter: parent.horizontalCenter; text: root.dateText.toLowerCase(); color: pal.dim }
      Item { width: 1; height: root.rh }
      T { text: "Arch Linux " + release.text().trim() + " (tty1)"; color: pal.dim; height: root.rh }
      Item { width: 1; height: root.rh * 0.5 }
      Row {
        height: root.rh
        T { text: root.host + " login: " }
        T { text: root.userName; color: pal.bright }
      }
      Item {
        width: parent.width; height: root.rh
        T { id: ask; text: "Password: " }
        PasswordField {
          id: pw
          host: root
          // PasswordField отступает на 18 px и место под отпечаток — вычитаем, чтобы звёздочки шли сразу за приглашением
          anchors { fill: parent; leftMargin: ask.width - 18 - fingerprintReserve; rightMargin: 0 }
          bare: true
          fieldWidth: width; fieldHeight: height
          fieldFontSize: root.fs; dotFontSize: root.fs; dotLetterSpacing: 0
          maskCharacter: "*"
          textAlignment: TextInput.AlignLeft
          fontFamily: pal.font
          textColor: pal.bright
          placeholderText: ""; placeholderColor: "transparent"
        }
        // пусто — свои курсор и надпись вместо надписей поля
        Rectangle {
          visible: pw.length === 0
          x: ask.width; width: parent.width - x; height: parent.height
          color: pal.bg
          T { visible: root.authenticatingPassword; text: "verifying..."; color: pal.warn }
          Rectangle {
            id: cursor
            visible: !root.authenticatingPassword
            width: root.cw; height: root.fs + 2; y: 1
            color: pal.accent
            SequentialAnimation on opacity {
              loops: Animation.Infinite; running: cursor.visible && root.awake && !root.reduceMotion
              PauseAnimation { duration: 530 } PropertyAction { value: 0 }
              PauseAnimation { duration: 530 } PropertyAction { value: 1 }
            }
          }
        }
      }
      Item { width: 1; height: root.rh * 0.5 }
      Row {
        height: root.rh
        T { visible: root.failed; text: "Login incorrect"; color: pal.alert; font.bold: true }
        T { visible: root.failedAttempts > 0; text: (root.failed ? "  " : "") + "[" + root.failedAttempts + " failed]"; color: root.failed ? pal.alert : pal.dim }
        T { visible: root.failedAttempts === 0; text: root.fingerprintConfigured ? "enter — log in, esc — clear, or touch the sensor" : "enter — log in, esc — clear"; color: pal.dim }
      }
    }
  }

  Timer { id: denyFor; interval: 1100 }
  onFailedAttemptsChanged: if (failedAttempts > 0) { clearing.stop(); clear = 1; denyFor.restart(); if (!reduceMotion) shakeAnim.restart() }
  onDeniedChanged: if (!denied) decrypt()
  SequentialAnimation {
    id: shakeAnim
    // рывками, без плавности
    PropertyAction { target: gate; property: "shake"; value: -14 } PauseAnimation { duration: 45 }
    PropertyAction { target: gate; property: "shake"; value: 11 } PauseAnimation { duration: 45 }
    PropertyAction { target: gate; property: "shake"; value: -6 } PauseAnimation { duration: 60 }
    PropertyAction { target: gate; property: "shake"; value: 4 } PauseAnimation { duration: 60 }
    PropertyAction { target: gate; property: "shake"; value: 0 }
  }
}
