import QtQuick
import Quickshell

// AngelOS (райс AngelOS — порт angelOS by MixaDoDs, MIT): его же экран блокировки «ngo» (modules/lock/NgoLock.qml:
// пиксельные обои, сердечки, пароль падающими сердцами, стрим-оверлей). Его код лежит в
// ~/.local/share/omarchy-angelos/shell (omarchy-rices/angelos); здесь только мост: вместо его Lock.qml (свой PAM)
// — объект lockScope с теми же полями поверх DesignBase. Пароль и PAM — стоковые Omarchy.
// Нет его кода — простое поле пароля, чтобы экран всё равно открывался.
DesignBase {
  id: root
  field: ngo.status === Loader.Ready ? ngoField : fallback
  // LockHost ждёт поле пароля с forceFocus(): у него поле внутри NgoLock — фокус уходит ему
  Item {
    id: ngoField
    function forceFocus() { if (ngo.item) ngo.item.forceActiveFocus() }
  }

  readonly property string screenName: {
    var w = root.QsWindow.window
    return w && w.screen ? w.screen.name : ""
  }

  // его Lock.qml → то, чем пользуется NgoLock
  QtObject {
    id: scope
    property string status: root.failureMessage
    property bool busy: root.authenticatingPassword
    property int fails: root.failedAttempts
    property bool unlocking: false
    property real lockedAt: Date.now()
    property bool caps: false
    readonly property bool previewing: root.preview
    readonly property string fx: "heart"
    property int hold: 0
    property var wished: null
    function submit(pw) { root.submitPassword(String(pw || "")) }
    function hurry() { root.wakeRequested() }
    function typed(length, added) { root.passwordTextEdited("x".repeat(Math.max(0, length))) }
  }

  Rectangle { anchors.fill: parent; color: "#1a0f24" }

  Loader {
    id: ngo
    anchors.fill: parent
    Component.onCompleted: setSource("file://" + Quickshell.env("HOME") + "/.local/share/omarchy-angelos/shell/modules/lock/NgoLock.qml", {
      "screenName": root.screenName, "primary": true, "lockScope": scope, "now": root.now, "preview": root.preview
    })
    Binding { target: ngo.item; property: "now"; value: root.now; when: ngo.status === Loader.Ready }
  }

  PasswordField {
    id: fallback
    host: root
    visible: ngo.status !== Loader.Ready
    anchors.centerIn: parent
  }
}
