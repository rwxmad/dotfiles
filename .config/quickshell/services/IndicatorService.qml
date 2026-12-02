pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  readonly property int nightTemperature: 4000
  readonly property int dayTemperature: 6500

  property bool stayAwake: false
  property bool nightLight: false
  property int pendingTemperature: 0

  function setNightLight(enabled: bool): void {
    nightLight = enabled;

    const temperature = enabled ? nightTemperature : dayTemperature;

    if (nightLightApply.running) {
      pendingTemperature = temperature;
      return;
    }

    applyTemperature(temperature);
  }

  function applyTemperature(temperature: int): void {
    nightLightApply.command = ["sh", "-c", `pgrep -x hyprsunset >/dev/null || { setsid uwsm-app -- hyprsunset >/dev/null 2>&1 & sleep 1; }; hyprctl hyprsunset temperature ${temperature}`];
    nightLightApply.running = true;
  }

  IpcHandler {
    target: "indicators"

    function toggleStayAwake(): void {
      root.stayAwake = !root.stayAwake;
    }

    function toggleNightLight(): void {
      root.setNightLight(!root.nightLight);
    }

    function stayAwake(): bool {
      return root.stayAwake;
    }
  }

  Process {
    running: true
    command: ["hyprctl", "hyprsunset", "temperature"]

    stdout: StdioCollector {
      onStreamFinished: {
        const temperature = Number(text.trim());
        root.nightLight = temperature > 0 && temperature < 6000;
      }
    }
  }

  Process {
    id: nightLightApply

    onRunningChanged: {
      if (running)
        return;
      if (root.pendingTemperature > 0) {
        const temperature = root.pendingTemperature;
        root.pendingTemperature = 0;
        root.applyTemperature(temperature);
      }
    }
  }
}
