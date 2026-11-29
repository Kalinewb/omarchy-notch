import QtQuick
import Quickshell
import Quickshell.Io
import QtTest
import "notch" as Notch

// The real notch, drawing one real Omarchy bar widget, for dev/hover.sh: what
// the pointer finds on it. Clicks are real Qt clicks through the notch window's
// own delivery (QtTest), so every handler a press would reach sees this one; the
// user's pointer is not moved.
ShellRoot {
  id: shellRoot

  readonly property string widgetPath: Quickshell.env("HOSTING_WIDGET")
    || (Quickshell.env("OMARCHY_SHELL_PATH") + "/plugins/panels/audio/Panel.qml")
  readonly property string widgetId: "audio"
  property var notchOverride: ({})

  QtObject {
    id: fakeRegistry
    property int revision: 1
    property var widgets: {
      var out = {}
      var component = Qt.createComponent("file://" + shellRoot.widgetPath, Component.PreferSynchronous)
      if (component.status === Component.Error) {
        console.warn("hosting-notch-shell: " + component.errorString())
        return out
      }
      out[shellRoot.widgetId] = {
        component: component,
        metadata: { displayName: "Audio", firstParty: false, pluginId: shellRoot.widgetId }
      }
      return out
    }
    function metadataFor(id) { var e = widgets[String(id)]; return e ? e.metadata : null }
    function availableIds() { return Object.keys(widgets) }
    function has(id) { return widgets[String(id)] !== undefined }
  }

  TestCase { id: driver; name: "hover"; when: false }

  // The first item under `from` with this objectName.
  function named(from, name) {
    if (!from) return null
    if (from.objectName === name) return from
    var kids = from.children || []
    for (var i = 0; i < kids.length; i++) {
      var found = named(kids[i], name)
      if (found) return found
    }
    return null
  }

  IpcHandler {
    target: "harness"

    // Click the middle of the named item, or `at` a fraction along it.
    function click(name: string, at: real): string {
      var window = notch.notchWindows[0]
      var item = window ? shellRoot.named(window.contentItem, name) : null
      if (!item) return "no item"
      if (item.width <= 0 || item.height <= 0) return "empty item"
      driver.mouseClick(item, item.width * at, item.height / 2, Qt.LeftButton)
      return "clicked"
    }
  }

  Notch.Bar {
    id: notch
    barWidgetRegistry: fakeRegistry
    barConfig: ({
      position: "top",
      transparent: false,
      layout: { left: [], center: [], right: [{ id: shellRoot.widgetId }] },
      notch: Object.assign({}, JSON.parse(Quickshell.env("NOTCH_HARNESS_CONFIG") || "{}"), shellRoot.notchOverride)
    })
  }
}
