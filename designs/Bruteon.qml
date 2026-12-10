import QtQuick
import Quickshell

// Bruteon (оболочка Darkkal44/Bruteon, GPL-3.0): его же экран блокировки — обои под затемнением, карточка-клавиша
// с часами, приветствием, аватаром и полем пароля «клавишами», погода, Wi-Fi, батарея, Caps Lock, его плеер и
// кнопки питания с подтверждением (lock/LockView.qml). Его код — в ~/.local/share/omarchy-bruteon/shell
// (omarchy-rices/bruteon); здесь только мост: его контроллер без своего PAM — адаптер applets/lock/BruteLock.qml,
// пароль и замок — стоковые Omarchy. Нет его кода — простое поле пароля, чтобы экран всё равно открывался.
DesignBase {
  id: root
  field: brute.status === Loader.Ready ? bruteField : fallback
  // LockHost ждёт поле пароля с forceFocus(): у него поле внутри LockView — фокус уходит ему
  Item {
    id: bruteField
    function forceFocus() { if (brute.item) brute.item.grab() }
  }

  Rectangle { anchors.fill: parent; color: "#0b0d10" }

  Loader {
    id: brute
    anchors.fill: parent
    source: "file://" + Quickshell.env("HOME") + "/.local/share/omarchy-bruteon/shell/applets/lock/BruteLock.qml"
    onLoaded: {
      item.submitRequested.connect(function(pw) { root.submitPassword(pw) })
      item.typed.connect(function(t) { root.passwordTextEdited(t) })
    }
    Binding { target: brute.item; property: "authenticating"; value: root.authenticatingPassword; when: brute.status === Loader.Ready }
    Binding { target: brute.item; property: "failureMessage"; value: root.failureMessage; when: brute.status === Loader.Ready }
    Binding { target: brute.item; property: "failedAttempts"; value: root.failedAttempts; when: brute.status === Loader.Ready }
    Binding { target: brute.item; property: "preview"; value: root.preview; when: brute.status === Loader.Ready }
  }

  PasswordField {
    id: fallback
    host: root
    visible: brute.status !== Loader.Ready
    anchors.centerIn: parent
  }
}
