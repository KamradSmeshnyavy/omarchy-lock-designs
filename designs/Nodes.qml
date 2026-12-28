import QtQuick
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

// nodes — блокировка райса Nodes (по видео u/Sturdy_Individual, код свой): стол в сетку, плашка с часами на линии во весь
// экран, над ней — что играет, со столбиками звука. Белая часть линии — заряд батареи. Начали печатать (или Enter) — часы
// сменяет поле пароля: квадрат на символ, справа имя; без ввода поле само уступает часам (ndLockBack). После входа линии
// сматываются, экран светлеет и отпускает стол: выход доигрывает Service.qml (leaving, exitMs). Размеры — пиксели видео.
DesignBase {
  id: root
  field: pw

  // ── для Service.qml: сколько длится выход и каким цветом он кончается ──
  property bool leaving: false
  readonly property int exitMs: reduceMotion ? 0 : 340
  readonly property color exitColor: pl.mix(pl.bg, pl.ink, 0.17)

  NdPal { id: pl }
  readonly property var pal: pl
  readonly property real k: width > 0 ? pl.scale(width, height) : 0.88
  function u(v) { return v * k }
  function fs(v) { return Math.max(11, v * k) }
  readonly property real tilt: reduceMotion ? 0 : Number(opt("ndLockTilt", 8))
  readonly property int back: Math.max(2, Number(opt("ndLockBack", 8)))
  readonly property color wall: pl.mix(pl.bg, pl.ink, 0.025)
  function part(a, b, v) { var t = Math.max(0, Math.min(1, (v - a) / (b - a))); return t * t * (3 - 2 * t) }

  // ── вход и выход ──
  property real enter: 0
  NumberAnimation on enter { from: 0; to: 1; duration: root.reduceMotion ? 1 : 420; running: true }
  property real gone: 0
  NumberAnimation { id: exit; target: root; property: "gone"; to: 1; duration: Math.max(1, root.exitMs) }
  onLeavingChanged: { exit.stop(); if (leaving) exit.start(); else gone = 0 }

  // ── часы или пароль ──
  property bool asking: false
  readonly property bool bad: failureMessage.length > 0
  onPasswordTextChanged: if (passwordText.length > 0) { asking = true; idle.restart() }
  onAuthenticatingPasswordChanged: { if (authenticatingPassword) asking = true; idle.restart() }
  onFailureMessageChanged: if (failureMessage.length > 0) { asking = true; idle.restart() }
  onFailedAttemptsChanged: if (failedAttempts > 0) shake.restart()
  Timer { id: idle; interval: root.back * 1000; onTriggered: if (!root.authenticatingPassword && root.asking) { root.asking = false; root.passwordTextEdited(""); if (root.bad) root.clearFailureRequested() } }

  // ── что играет ──
  readonly property var player: { var l = Mpris.players.values; return l.find(p => p.isPlaying && p.trackTitle) || l.find(p => p.trackTitle) || null }
  readonly property bool playing: player !== null && player.isPlaying
  property var levels: []
  Process {
    running: root.playing && root.loadBackground && !root.leaving   // скрытый предпросмотр держит дизайн загруженным: слушать только на экране
    command: ["bash", "-c", "exec cava -p <(printf '%s' \"$1\")", "omarchy-nodes-lock",
      ["[general]", "bars = 32", "framerate = 30", "[input]", "method = pipewire", "source = auto",
       "[output]", "method = raw", "raw_target = /dev/stdout", "data_format = ascii", "ascii_max_range = 38",
       "bar_delimiter = 59", "frame_delimiter = 10", "[smoothing]", "noise_reduction = 60", ""].join("\n")]
    onRunningChanged: if (!running) root.levels = []
    stdout: SplitParser {
      property string last: ""
      onRead: data => { if (data === last) return; last = data; root.levels = data.split(";").filter(x => x !== "").map(Number) }
    }
  }

  // ── заряд ──
  readonly property var bat: UPower.displayDevice
  readonly property bool hasBat: bat !== null && bat.isLaptopBattery
  readonly property real charge: hasBat ? Math.max(0, Math.min(1, bat.percentage)) : 1
  readonly property bool low: hasBat && charge < 0.15 && UPower.onBattery

  // ── стол и сетка ──
  Rectangle { anchors.fill: parent; color: pl.mix(root.wall, root.exitColor, root.part(0.72, 1, root.gone)) }
  HoverHandler {
    id: mouse
    onPointChanged: { root.nx = Math.max(-1, Math.min(1, (point.position.x / root.width - 0.5) * 2)); root.ny = Math.max(-1, Math.min(1, (point.position.y / root.height - 0.5) * 2)) }
  }
  property real nx: 0
  property real ny: 0
  property real sx: root.reduceMotion ? 0 : pl.snap(-nx * u(10))
  property real sy: root.reduceMotion ? 0 : pl.snap(-ny * u(10))
  Behavior on sx { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
  Behavior on sy { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
  readonly property real ox: Math.round(width / 2) + sx
  readonly property real oy: Math.round(height / 2 - u(62)) + sy
  readonly property real step: Math.round(u(72))

  Item {
    id: net
    anchors.fill: parent
    readonly property real n: 1 - root.part(0, 0.4, root.gone)      // мелкая сетка уходит первой
    readonly property real e: 1 - root.part(0.2, 0.9, root.gone)    // линии по краям плашек
    component Line: Rectangle { property real a: 0.056; color: pl.alpha(pl.ink, a) }
    Repeater {
      model: Math.ceil(root.width / root.step) + 2
      Line {
        required property int index
        readonly property int j: index - Math.floor((model_ + 1) / 2)
        readonly property int model_: Math.ceil(root.width / root.step) + 1
        visible: j !== 0
        x: root.ox + j * root.step; width: 1; height: net.height * net.n
      }
    }
    Repeater {
      model: Math.ceil(root.height / root.step) + 3
      Line {
        required property int index
        readonly property int j: index - Math.floor(root.oy / root.step) - 1
        visible: j !== 0
        y: root.oy + j * root.step; height: 1; width: net.width * net.n
      }
    }
    Line { a: 0.11; x: root.ox; width: 1; height: net.height * net.e }
    Repeater {
      model: Math.ceil(root.height / root.step) + 3
      Line { required property int index; a: 0.11; x: root.ox - 4; width: 9; height: 1; y: root.oy + (index - Math.floor(root.oy / root.step) - 1) * root.step; visible: net.n > 0.5 }
    }
    // края плашки: линии во весь экран
    Line { a: 0.115; x: root.ox + box.x; width: 1; height: net.height * net.e }
    Line { a: 0.115; x: root.ox + box.x + box.width; width: 1; height: net.height * net.e }
    Line { a: 0.08; y: root.oy + box.y; height: 1; width: net.width * net.e }
    Line { a: 0.08; y: root.oy + box.y + box.height; height: 1; width: net.width * net.e }

    // линия заряда: вход — слева направо, выход — к плашке с обеих сторон
    readonly property real run: root.part(0.12, 0.75, root.enter)
    readonly property real shut: root.part(0.45, 1, root.gone)
    readonly property real a1: root.width * net.shut * 0.5
    readonly property real a2: root.width * (root.charge * net.run) * (1 - net.shut) + root.width * 0.5 * net.shut
    Line { a: 0.27; y: root.oy; x: net.a2; width: Math.max(0, root.width - net.a2) * (1 - net.shut); height: 1 }
    Rectangle { y: root.oy - 0.5; x: net.a1; width: Math.max(0, net.a2 - net.a1); height: 1.5; color: root.low ? pl.accent : pl.ink; opacity: 0.72 * (1 - root.part(0.85, 1, root.gone)) }
    Repeater {
      model: Math.ceil(root.width / root.step) + 2
      Line { required property int index; a: 0.3; y: root.oy - 3; height: 7; width: 1; x: root.ox + (index - Math.floor(root.ox / root.step) - 1) * root.step; visible: net.n > 0.5 }
    }
  }
  // темнее у самых краёв
  Repeater {
    model: 4
    Rectangle {
      required property int index
      readonly property bool wide: index < 2
      width: wide ? root.width : root.u(46); height: wide ? root.u(46) : root.height
      x: index === 3 ? root.width - width : 0; y: index === 1 ? root.height - height : 0
      opacity: 1 - root.part(0.6, 1, root.gone)
      gradient: Gradient {
        orientation: wide ? Gradient.Vertical : Gradient.Horizontal
        GradientStop { position: index === 0 || index === 2 ? 0 : 1; color: pl.alpha(Qt.rgba(0, 0, 0, 1), pl.light ? 0.06 : 0.2) }
        GradientStop { position: index === 0 || index === 2 ? 1 : 0; color: "transparent" }
      }
    }
  }

  // ── плашки ──
  Item {
    id: group
    x: root.ox; y: root.oy
    width: 0; height: 0
    property real rx: root.ny * root.tilt * 0.5
    property real ry: -root.nx * root.tilt
    Behavior on rx { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on ry { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    transform: [
      Rotation { axis { x: 1; y: 0; z: 0 } angle: group.rx },
      Rotation { axis { x: 0; y: 1; z: 0 } angle: group.ry }
    ]

    // часы ↔ пароль
    NdBox {
      id: box
      pal: pl
      property real t: root.asking ? 1 : 0
      Behavior on t { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
      readonly property real off: root.part(0.12, 0.6, root.gone)
      property real push: 0
      width: Math.round(root.u(420 + 38 * t)) * (1 - 0.06 * off); height: Math.round(root.u(151 - 66 * t))
      x: Math.round(-width / 2 + root.u(push)); y: Math.round(root.u(-76 + 33 * t + 16 * off))
      arm: root.u(18); thick: 2; corner: root.bad ? pl.alert : pl.ink
      opacity: Math.min(1, root.enter * 5) * (1 - off)

      Item {
        anchors.fill: parent
        opacity: Math.max(0, 1 - box.t * 2)
        visible: opacity > 0
        NdT { cross: root; cx: 210; cy: 65; size: 76; font.weight: Font.Light; text: root.time }
        NdT { visible: root.showDate; cross: root; cx: 210; cy: 122; size: 15.5; color: pl.sub; text: { var s = pl.locale.toString(root.now, pl.ru ? "dddd, d MMMM" : "dddd, d MMMM"); return s.charAt(0).toUpperCase() + s.slice(1) } }
      }
      Item {
        anchors.fill: parent
        opacity: Math.max(0, box.t * 2 - 1)
        visible: opacity > 0
        NdT { id: who; cross: root; edge: 441; cy: 43; size: 12.5; w: 120; color: pl.sub; text: root.userName }
        // квадрат на символ; длинный пароль — теснее
        Repeater {
          model: root.passwordText.length
          Rectangle {
            required property int index
            readonly property real pitch: Math.min(19, 290 / Math.max(1, root.passwordText.length))
            readonly property real s: Math.max(2, root.u(Math.min(10, pitch * 0.6)))
            x: root.u(26 + index * pitch); y: Math.round(box.height / 2 - s / 2); width: s; height: s
            color: root.bad ? pl.alert : pl.ink
            property real pop: 0
            NumberAnimation on pop { from: 0; to: 1; duration: 90; running: true }
            scale: 0.4 + 0.6 * pop
          }
        }
        Rectangle {
          readonly property real pitch: Math.min(19, 290 / Math.max(1, root.passwordText.length))
          visible: !root.authenticatingPassword && beat.on
          x: root.u(26 + root.passwordText.length * pitch); y: Math.round(box.height / 2 - height / 2); width: 2; height: root.u(26); color: pl.ink
          Timer { id: beat; property bool on: true; interval: 530; repeat: true; running: root.asking && root.inputEnabled; onTriggered: on = !on }
        }
      }
      PasswordField {
        id: pw
        host: root
        anchors.fill: parent
        bare: true; quiet: true
        textColor: "transparent"; placeholderColor: "transparent"; placeholderText: ""
        onKeyed: key => {
          idle.restart()
          if (key === Qt.Key_Escape) { root.asking = false; if (root.bad) root.clearFailureRequested() }
          else if (key === Qt.Key_Return || key === Qt.Key_Enter) root.asking = true
        }
      }
    }
    SequentialAnimation {
      id: shake
      NumberAnimation { target: box; property: "push"; from: 0; to: -10; duration: 45 }
      NumberAnimation { target: box; property: "push"; to: 9; duration: 65 }
      NumberAnimation { target: box; property: "push"; to: -5; duration: 60 }
      NumberAnimation { target: box; property: "push"; to: 0; duration: 55 }
    }
    NdT {
      cross: root; cx: 0; cy: 98; size: 13; w: 520
      readonly property string say: root.authenticatingPassword ? pl.tr("Checking…", "Проверяю…")
        : root.bad ? (root.failedAttempts > 0 ? pl.tr("Wrong password", "Неверный пароль") + (root.failedAttempts > 1 ? "  ·  " + root.failedAttempts : "") : root.failureMessage) : ""
      opacity: say !== "" && root.asking && !root.leaving ? 1 : 0
      color: root.bad && !root.authenticatingPassword ? pl.alert : pl.sub
      text: say
    }

    // музыка
    Item {
      id: song
      readonly property real off: root.part(0.42, 0.9, root.gone)
      readonly property real come: root.player ? root.part(0.2, 0.6, root.enter) : 0
      visible: root.player !== null
      opacity: come * (1 - off)
      x: Math.round(root.u(-210)); y: Math.round(root.u(-208 + 18 * (1 - come) + 14 * off))
      width: Math.round(root.u(420)); height: Math.round(root.u(113))
      scale: 1 - 0.05 * off
      Rectangle { x: parent.width / 2 - 1; y: parent.height; width: 2; height: Math.max(0, box.y - song.y - song.height); color: pl.ink; opacity: 0.6 }
      NdBox { anchors.fill: parent; pal: pl; arm: root.u(12); thick: 2 }
      NdT { cross: root; cx: 210; cy: 28; size: 17; w: 380; text: root.player ? root.player.trackTitle : "" }
      NdT { cross: root; cx: 210; cy: 50; size: 12.5; w: 380; color: pl.sub; text: root.player ? root.player.trackArtist || root.player.identity || "" : "" }
      Repeater {
        model: 32
        Rectangle {
          required property int index
          readonly property real v: Math.min(38, root.levels[index] || 0)
          x: root.u(21 + index * 12.2); width: root.u(8); height: Math.max(1.5, root.u(v)); y: root.u(103) - height
          color: pl.ink; opacity: 0.62 + 0.38 * v / 38
        }
      }
    }
  }

  NdT {
    cross: root; x: Math.round(root.width / 2 - width / 2); y: Math.round(root.height - root.u(44) - height / 2)
    size: 12.5; color: pl.sub; opacity: (1 - root.part(0.7, 1, root.gone)) * Math.min(1, root.enter * 2)
    readonly property string gap3: "    "
    text: root.asking ? pl.tr("Type your password", "Введите пароль") + gap3 + pl.tr("Enter unlock", "Enter — войти") + gap3 + pl.tr("Ctrl+Backspace clear", "Ctrl+Backspace — стереть") + gap3 + pl.tr("Esc back", "Esc — назад")
      : root.fingerprintConfigured ? pl.tr("Type your password, or touch the sensor", "Введите пароль или приложите палец")
      : pl.tr("Type your password, or press Enter", "Введите пароль или нажмите Enter")
  }
}
