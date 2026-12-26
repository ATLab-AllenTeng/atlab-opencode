// [atlab] Company build: tree-sitter parsers come from the install package, never from the network.
// atlab/fetch-parsers.ts downloads the parsers listed in parsers-config.ts into a `parsers` folder that ships
// next to opencode.exe. Without that folder only the parsers bundled with opentui highlight code.
import fs from "fs"
import path from "path"
import type { FiletypeParserOptions } from "@opentui/core"

export function localParsers(dir = defaultDir()): FiletypeParserOptions[] {
  const manifest = path.join(dir, "parsers.json")
  if (!fs.existsSync(manifest)) return []
  const parsed = JSON.parse(fs.readFileSync(manifest, "utf8")) as { parsers: FiletypeParserOptions[] }
  return parsed.parsers.flatMap((parser) => {
    const local = {
      ...parser,
      wasm: resolve(dir, parser.wasm),
      queries: {
        highlights: parser.queries.highlights.map((file) => resolve(dir, file)),
        ...(parser.queries.injections
          ? { injections: parser.queries.injections.map((file) => resolve(dir, file)) }
          : {}),
      },
    }
    const files = [local.wasm, ...local.queries.highlights, ...(local.queries.injections ?? [])]
    // Drop a parser whose files are missing rather than letting opentui treat a bad entry as a URL to fetch.
    if (!files.every((file) => file && fs.existsSync(file))) return []
    return [local]
  })
}

function defaultDir() {
  return process.env["OPENCODE_ATLAB_PARSERS_DIR"] ?? path.join(path.dirname(process.execPath), "parsers")
}

// Only plain relative paths inside the parsers folder are accepted; anything else (URL, absolute, ..) is dropped.
function resolve(dir: string, file: string) {
  if (/^[a-z]+:/i.test(file) || path.isAbsolute(file)) return ""
  const full = path.resolve(dir, file)
  if (!full.startsWith(path.resolve(dir) + path.sep)) return ""
  return full
}
