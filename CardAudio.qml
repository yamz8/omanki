import QtQuick
import QtMultimedia

// The two clips a card can carry. In a file of its own so that Reviewer loads
// it only for a deck that has audio: a text deck then costs no audio backend,
// and a system without QtMultimedia loses sound rather than the plugin.
Item {
  id: root

  property url front: ""
  property url back: ""

  function play(face) {
    root.stop()
    var clip = face === "back" ? backPlayer : frontPlayer
    if (String(clip.source)) clip.play()
  }

  function stop() {
    frontPlayer.stop()
    backPlayer.stop()
  }

  MediaPlayer { id: frontPlayer; source: root.front; audioOutput: AudioOutput {} }
  MediaPlayer { id: backPlayer; source: root.back; audioOutput: AudioOutput {} }
}
