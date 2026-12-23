import QtQuick
import Quickshell
import Quickshell.Io

// Caelestia (caelestia-dots/shell в переносе omacale, GPL-3.0): её же экран блокировки — квадрат с замком
// раскрывается в карточку с погодой, системой, плеером, часами, паролем фигурами Material, ресурсами и уведомлениями,
// а после входа закрывается обратно. Код — в ~/.local/share/omarchy-caelestia/shell (omarchy-rices/caelestia); здесь
// только мост: LockUi читает поля стокового LockView, а они у DesignBase те же. Пароль и PAM — стоковые Omarchy.
// Нет кода Caelestia — простое поле пароля, чтобы экран всё равно открывался.
DesignBase {
  id: root
  field: cae.status === Loader.Ready ? caeField : fallback
  // LockHost ждёт поле пароля с forceFocus(): у неё печать ловит элемент внутри LockUi
  Item {
    id: caeField
    function forceFocus() { if (cae.item) cae.item.grab() }
  }

  // Видео-обои: оболочка рисует только кадр — его готовит стоковый poster.sh
  property string videoPosterPath: ""
  readonly property bool videoWall: /\.(mp4|m4v|mov|webm|mkv|avi)$/i.test(backgroundPath)
  onBackgroundPathChanged: poster.refresh()
  onLoadBackgroundChanged: poster.refresh()
  Process {
    id: poster
    property string path: ""
    function refresh() {
      if (!root.videoWall) { root.videoPosterPath = ""; return }
      if (running || !root.loadBackground || (path === root.backgroundPath && root.videoPosterPath)) return
      path = root.backgroundPath
      command = ["bash", (Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy") + "/shell/plugins/lock/poster.sh", path]
      running = true
    }
    stdout: StdioCollector { id: posterOut; waitForEnd: true }
    onExited: function(code) {
      if (path !== root.backgroundPath) refresh()
      else root.videoPosterPath = code === 0 ? String(posterOut.text || "").trim() : ""
    }
  }

  Rectangle { anchors.fill: parent; color: root.bg }

  Loader {
    id: cae
    anchors.fill: parent
    source: "file://" + Quickshell.env("HOME") + "/.local/share/omarchy-caelestia/shell/modules/lock/LockUi.qml"
    onLoaded: item.view = root
  }

  PasswordField {
    id: fallback
    host: root
    visible: cae.status !== Loader.Ready
    anchors.centerIn: parent
  }
}
