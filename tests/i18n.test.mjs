// Catalog tests.
//
//   node tests/i18n.test.mjs
//
// A missing key does not throw: the surface shows the key itself, which nobody
// sees until they reach that screen. So the code and the catalogs are compared
// as source, in both directions, and every language is held to en.json.

import { readFileSync, readdirSync } from "node:fs"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

const root = join(dirname(fileURLToPath(import.meta.url)), "..")
const read = (f) => readFileSync(join(root, f), "utf8")
const uncommented = (s) => s.replace(/^\s*\/\/.*$/gm, "")

let pass = 0, fail = 0
const t = (name, bad) => {
  if (!bad.length) { pass++; console.log("  ok   " + name) }
  else { fail++; console.log("  FAIL " + name); bad.forEach((b) => console.log("         " + b)) }
}

const en = JSON.parse(read("i18n/en.json"))
const qml = readdirSync(root).filter((f) => f.endsWith(".qml"))
const code = Object.fromEntries([...qml, "Anki.js"].map((f) => [f, uncommented(read(f))]))
const all = Object.values(code).join("\n")

const namespaces = [...new Set(Object.keys(en).map((k) => k.split(".")[0]))].join("|")
const KEY = new RegExp(`"((?:${namespaces})\\.[A-Za-z]+)"`, "g")
const used = new Set([...all.matchAll(KEY)].map((m) => m[1]))
for (const m of all.matchAll(/(?<!function )\bfailure\("([A-Za-z]+)"/g)) used.add("error." + m[1])

console.log("\nthe code and the catalog agree")
t("every key used is in en.json", [...used].filter((k) => !(k in en)))
t("every key in en.json is used", Object.keys(en).filter((k) => !used.has(k)))

// fn() on a plain string, or f() on a plural, would show the key or lose a form.
const wrong = []
for (const m of all.matchAll(/\b(?:strings|tr)\.(fn?)\("([\w.]+)"/g))
  if ((typeof en[m[2]] === "object") !== (m[1] === "fn")) wrong.push(`${m[1]}("${m[2]}")`)
t("counts are plural entries and nothing else is", wrong)

const literals = []
for (const f of qml)
  for (const m of code[f].replace(/[!=]== "[^"]*"/g, "").replace(KEY, "").matchAll(/\b(text|tooltipText|placeholderText|meta):[^\n]*"[^"\n]*[A-Za-z]{2,}[^"\n]*"/g))
    if (!/strings\.|modelData/.test(m[0])) literals.push(`${f}: ${m[0].trim()}`)
t("no surface shows a string written into the QML", literals)

console.log("\nevery catalog")
const holes = (s) => [...new Set(s.match(/%[1-9]/g) || [])].sort().join()
const forms = (v) => (typeof v === "string" ? [v] : Object.values(v))
for (const file of readdirSync(join(root, "i18n")).sort()) {
  const catalog = JSON.parse(read("i18n/" + file))
  const bad = []
  for (const [key, value] of Object.entries(catalog)) {
    if (!(key in en)) { bad.push(key + ": not in en.json"); continue }
    if (typeof value !== typeof en[key]) { bad.push(key + ": plural in one and not the other"); continue }
    if (typeof value === "object" && !value.other) bad.push(key + ": no \"other\" form")
    // A form may leave out the count ("one card"), but never invent a hole.
    const want = holes(forms(en[key]).join())
    for (const form of forms(value)) {
      const got = holes(form)
      if (typeof value === "string" ? got !== want : got.split(",").some((h) => h && !want.includes(h)))
        bad.push(`${key}: has ${got || "no holes"}, en.json has ${want || "none"}`)
    }
  }
  t(file + " matches en.json", bad)
}

console.log(`\n${pass} passed, ${fail} failed`)
process.exit(fail ? 1 : 0)
