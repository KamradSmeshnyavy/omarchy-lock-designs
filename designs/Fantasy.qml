import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons

// Fantasy (райс Fantasy, свой): загрузка картриджа фэнтези-консоли. Тёмный фон палитры; по центру картридж с
// наклейкой — полосы всех 16 цветов и «FANTASY» с именем палитры; под ним шкала загрузки, которая заполняется
// клетками по цветам 0…F; затем часы и строка кода «> unlock("•••")» с мигающим курсором-блоком — это поле пароля.
// Неверный пароль — строка «ERROR: BAD KEY» красным и шкала загружается заново. Пароль и PAM — стоковые Omarchy.
DesignBase {
  id: root
  field: pw
  FxPal { id: fp }
  FileView { id: hostFile; path: "/etc/hostname"; printErrors: false }
  readonly property real s: Math.max(1, Math.round(height / 1080 * 2) / 2)
  readonly property bool failed: root.failureMessage.length > 0
  onFailedChanged: if (failed) { load = 0; loading.restart() }

  Rectangle { anchors.fill: parent; color: fp.bg }

  property real load: 0
  NumberAnimation on load { id: loading; from: 0; to: 1; duration: root.reduceMotion ? 0 : 1400; easing.type: Easing.Linear; running: true }
  readonly property int cells: Math.floor(load * 16)
  property bool blink: true
  Timer { interval: 500; repeat: true; running: true; onTriggered: root.blink = !root.blink }

  Column {
    anchors.centerIn: parent
    spacing: 26 * root.s

    // картридж
    Item {
      anchors.horizontalCenter: parent.horizontalCenter
      width: 300 * root.s; height: 340 * root.s
      Rectangle { x: 10 * root.s; y: 10 * root.s; width: parent.width; height: parent.height; color: Qt.rgba(0, 0, 0, 0.5); antialiasing: false }
      Rectangle {
        width: parent.width; height: parent.height
        color: fp.dim; antialiasing: false
        Rectangle { width: 40 * root.s; height: 30 * root.s; color: fp.bg; antialiasing: false }
        // наклейка
        Rectangle {
          x: 28 * root.s; y: 44 * root.s; width: parent.width - 56 * root.s; height: 210 * root.s
          color: fp.panel; antialiasing: false
          Column {
            anchors.top: parent.top; width: parent.width
            Repeater { model: 16; Rectangle { required property int index; width: parent.width; height: 6 * root.s; color: fp.col(index); antialiasing: false } }
          }
          Text { anchors.horizontalCenter: parent.horizontalCenter; y: 116 * root.s; text: "FANTASY"; color: fp.fg; font.family: fp.title; font.pixelSize: 20 * root.s }
          Text { anchors.horizontalCenter: parent.horizontalCenter; y: 152 * root.s; width: parent.width - 20 * root.s; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: fp.ok ? String(fp.t.title).replace(/^Fantasy /, "").toUpperCase() : "CART"; color: fp.yellow; font.family: fp.title; font.pixelSize: 9 * root.s }
          Image { anchors.horizontalCenter: parent.horizontalCenter; y: 172 * root.s; width: 32 * root.s; height: 32 * root.s; source: fp.sprite("hero"); smooth: false; fillMode: Image.PreserveAspectFit }
        }
        Row {
          anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
          spacing: 12 * root.s
          Repeater { model: 7; Rectangle { width: 16 * root.s; height: 26 * root.s; color: fp.bg; antialiasing: false } }
        }
      }
    }
    // загрузка
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 4 * root.s
      Repeater { model: 16; Rectangle { required property int index; width: 22 * root.s; height: 22 * root.s; antialiasing: false; color: index < root.cells ? fp.col(index) : fp.panel } }
    }
    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.load < 1 ? "LOADING CART… " + Math.round(root.load * 100) + "%" : root.time; color: fp.fg; font.family: fp.title; font.pixelSize: (root.load < 1 ? 10 : 30) * root.s }
    // строка кода с паролем
    Item {
      anchors.horizontalCenter: parent.horizontalCenter
      width: 560 * root.s; height: 44 * root.s
      opacity: root.load >= 1 ? 1 : 0
      Rectangle { anchors.fill: parent; color: fp.panel; antialiasing: false }
      Rectangle { width: 6 * root.s; height: parent.height; color: root.failed ? fp.red : fp.accent; antialiasing: false }
      Text { id: pre; x: 20 * root.s; anchors.verticalCenter: parent.verticalCenter; text: "> unlock(\""; color: fp.pink; font.family: fp.mono; font.pixelSize: 20 * root.s }
      PasswordField {
        id: pw
        host: root
        x: pre.x + pre.implicitWidth; width: parent.width - x - 60 * root.s; height: parent.height
        bare: true
        fieldWidth: width
        fieldHeight: height
        fieldFontSize: 20 * root.s
        dotFontSize: 20 * root.s
        dotLetterSpacing: 2 * root.s
        maskCharacter: "•"
        textAlignment: TextInput.AlignLeft
        fontFamily: fp.mono
        textColor: fp.green
        placeholderColor: fp.dim
        placeholderText: root.userName
      }
      Text { anchors.right: parent.right; anchors.rightMargin: 16 * root.s; anchors.verticalCenter: parent.verticalCenter; text: "\")" + (root.blink ? "█" : " "); color: fp.pink; font.family: fp.mono; font.pixelSize: 20 * root.s }
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: root.failed ? "ERROR: BAD KEY" : root.authenticatingPassword ? "RUNNING…" : "-- " + root.userName + "@" + (hostFile.text().trim() || "cart")
      color: root.failed ? fp.red : fp.dim
      font.family: fp.title; font.pixelSize: 9 * root.s
    }
  }
}
