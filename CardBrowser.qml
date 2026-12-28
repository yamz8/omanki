import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Anki.js" as Anki

// Look a card up instead of waiting to be asked it. A deck built from your own
// notes is also a reference, and the answer you need now is usually on a card
// that is not due for weeks. The whole deck is listed, face up, and typing
// narrows it — the same shape as the shell's keybinding list, so it needs no
// learning.
//
// Read-only on purpose: looking a card up is not reviewing it, so nothing here
// touches the schedule.
Column {
  id: root

  Strings { id: strings }

  // Every card, not the tag-filtered session: a lookup is about the deck, and a
  // card hidden by today's filter is still something you may want to find.
  property var cards: []
  // Only read, to mark a card that has been taken out of the rotation: found
  // here and never asked, it would otherwise look like any other.
  property var progress: ({})
  property int listHeight: Style.space(360)

  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property string fontFamily: Style.font.family

  signal dismissed()

  readonly property var results: Anki.searchCards(root.cards, queryField.text)

  spacing: Style.spacing.md

  // Caught here for the same reason the composer catches it: the field holds
  // focus, so the overlay's key catcher never sees the key.
  Keys.onEscapePressed: function(event) {
    root.dismissed()
    event.accepted = true
  }

  function reset() {
    queryField.text = ""
    list.currentIndex = 0
    list.positionViewAtBeginning()
  }

  function focusFirst() {
    queryField.forceActiveFocus()
  }

  // A new query starts from its best match rather than wherever the cursor was
  // in a list that no longer exists.
  onResultsChanged: {
    list.currentIndex = 0
    list.positionViewAtBeginning()
  }

  // The arrows wrap, as in the shell's keybinding list: ↑ on opening lands on
  // the last card. A page jump stops at the ends instead, so holding PgDn
  // cannot fling the cursor back to the top.
  function step(delta, wrap) {
    var n = root.results.length
    if (!n) return
    var i = list.currentIndex + delta
    list.currentIndex = wrap ? ((i % n) + n) % n : Math.max(0, Math.min(n - 1, i))
  }

  TextField {
    id: queryField
    width: parent.width
    placeholderText: strings.f("browse.search")
    foreground: root.foreground
    accent: root.accent
    font.family: root.fontFamily
    font.pixelSize: Style.font.body

    // The field keeps focus while the arrows walk the list, so typing and
    // moving never need a mode switch between them.
    Keys.onUpPressed: function(event) { root.step(-1, true); event.accepted = true }
    Keys.onDownPressed: function(event) { root.step(1, true); event.accepted = true }
    Keys.onPressed: function(event) {
      var page = Math.max(1, Math.floor(list.height / Style.space(56)))
      if (event.key === Qt.Key_PageUp) { root.step(-page, false); event.accepted = true }
      else if (event.key === Qt.Key_PageDown) { root.step(page, false); event.accepted = true }
    }
  }

  Text {
    textFormat: Text.PlainText
    width: parent.width
    text: queryField.text.trim()
        ? strings.fn("browse.matches", root.cards.length, [strings.n(root.results.length)])
        : strings.fn("stats.cards", root.cards.length)
    color: root.foreground
    opacity: 0.5
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }

  ListView {
    id: list
    width: parent.width
    height: root.listHeight
    // Nothing to list is nothing to hold room for, or the line saying so would
    // sit under half a screen of empty space.
    visible: root.results.length > 0
    clip: true
    spacing: Style.space(2)
    model: root.results
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: 0

    delegate: Rectangle {
      id: row
      required property var modelData
      required property int index

      width: ListView.view.width
      height: rowColumn.implicitHeight + Style.spacing.sm * 2
      radius: Style.cornerRadius
      color: ListView.isCurrentItem ? Util.alpha(root.accent, 0.14) : "transparent"

      MouseArea {
        anchors.fill: parent
        onClicked: list.currentIndex = row.index
      }

      Column {
        id: rowColumn
        anchors.verticalCenter: parent.verticalCenter
        x: Style.spacing.md
        width: parent.width - Style.spacing.md * 2
        spacing: Style.space(2)

        Text {
          textFormat: Text.PlainText
          width: parent.width
          wrapMode: Text.Wrap
          text: row.modelData.front
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
        }

        Text {
          textFormat: Text.PlainText
          width: parent.width
          wrapMode: Text.Wrap
          text: row.modelData.back
          color: root.accent
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }

        Text {
          textFormat: Text.PlainText
          width: parent.width
          readonly property bool suspended: Anki.stateFor(root.progress, row.modelData.id).suspended === true
          visible: text !== ""
          text: (suspended ? [strings.f("browse.suspended")] : [])
              .concat(row.modelData.tags.length ? ["#" + row.modelData.tags.join("  #")] : [])
              .join(Anki.SEPARATOR)
          color: root.foreground
          opacity: 0.4
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  Text {
    textFormat: Text.PlainText
    width: parent.width
    visible: root.results.length === 0
    horizontalAlignment: Text.AlignHCenter
    text: root.cards.length ? strings.f("browse.noMatch") : strings.f("browse.emptyDeck")
    color: root.foreground
    opacity: 0.55
    font.family: root.fontFamily
    font.pixelSize: Style.font.body
  }

  Text {
    textFormat: Text.PlainText
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.Wrap
    text: strings.f("browse.hint")
    color: root.foreground
    opacity: 0.4
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }
}
