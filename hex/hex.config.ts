import { defineHexConfig } from "@hex/commands"

// Match standalone hesitations, including runs like "um, yyy, uh".
// Keep uppercase acronyms, words with Polish letters, and compounds like "uh-huh".
const hesitation = /(?:[Uu]m+|[Uu]h+|[Ee]rm+|[Yy]y{2,}|[Ee]e{2,}|[Ee]m{2,})(?=$|[\s,.;:!?…])(?:,|…|\.{3})?[ \t]*/
const leading = new RegExp(`(^|[.!?][ \\t]+)(?:${hesitation.source})+(?:[.!?][ \\t]*)?(\\p{L}?)`, "gu")
const middle = new RegExp(`,?[ \\t]+(?:${hesitation.source})+`, "gu")

function cleanLine(text: string) {
  const line = text.replace(leading, (_, prefix, letter) => prefix + letter.toUpperCase())
  return line.replace(middle, (match, index) => {
    const next = line[index + match.length]
    return !next || /[,.;:!?…]/.test(next) ? "" : " "
  })
}

export default defineHexConfig({
  transformations: {
    "remove-fillers-en-pl": {
      name: "Remove filler words (English & Polish)",
      description: "Remove um, uh, erm, yyy, eee, emm and longer variants in auto-detect mode.",
      transform: (text) => text.split(/(\r?\n)/).map(cleanLine).join(""),
    },
  },
})
