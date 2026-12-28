import QtQuick
import qs.Commons as Commons
import "Anki.js" as Anki

// omanki's own catalog, in whatever language Omarchy is set to. Every file that
// shows words mounts one, and calls it inside bindings so that switching
// language re-renders them without a restart.
//
// On top of the shell's t() and tn() this fills the %1 holes itself, in one
// pass. Chained .arg() calls would fill a "%2" that arrived inside the first
// value, and some of these values are deck paths and tags the user typed.
Commons.Translations {
  id: root

  directory: Qt.resolvedUrl("i18n")

  // A number in the language's digits and decimal separator.
  function n(value, decimals) {
    return Commons.I18n.formatNumber(value, decimals)
  }

  // A string with its holes filled.
  function f(key, values) {
    return Anki.fill(root.t(key), values)
  }

  // A string that counts: %1 is the count, and anything in `rest` follows it.
  function fn(key, count, rest) {
    return Anki.fill(root.tn(key, count), [root.n(count)].concat(rest || []))
  }

  // What went wrong, from the { code, values } a refusal carries.
  function problem(failure) {
    return failure ? root.f("error." + failure.code, (failure.values || []).map(function(v) { return root.n(v) })) : ""
  }

  function percent(fraction) {
    return root.f("stats.percent", [root.n(Anki.percent(fraction))])
  }
}
