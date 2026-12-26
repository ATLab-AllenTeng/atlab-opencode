#!/usr/bin/env bun
// [atlab] Download the TUI's tree-sitter parsers (packages/tui/src/parsers-config.ts) for the install package,
// so the company build highlights code from local files instead of fetching from GitHub at runtime.
//
//   bun atlab/fetch-parsers.ts <out-dir>
//
// Writes <out-dir>/parsers.json plus one folder per filetype. Paths in parsers.json are relative to <out-dir>.
// nvim-treesitter queries on a moving branch are pinned to the commit the branch points at right now,
// and every file's source URL and SHA256 are recorded in parsers.json (grammars: MIT; nvim-treesitter queries: Apache-2.0).
import path from "path"
import { mkdir, rm } from "fs/promises"
import config from "../packages/tui/src/parsers-config"

const out = path.resolve(process.argv[2] ?? "")
if (!process.argv[2]) throw new Error("usage: bun atlab/fetch-parsers.ts <out-dir>")

const commit = await pinCommit()
await rm(out, { recursive: true, force: true })

const files: Record<string, { url: string; sha256: string }> = {}
const parsers = await Promise.all(
  config.parsers.map(async (parser) => {
    const dir = parser.filetype
    await mkdir(path.join(out, dir), { recursive: true })
    const save = async (url: string, name: string) => {
      const pinned = url
        // github.com/<owner>/<repo>/raw/<ref>/<path> is a redirect to raw.githubusercontent.com; go there directly
        .replace(/^https:\/\/github\.com\/([^/]+)\/([^/]+)\/raw\//, "https://raw.githubusercontent.com/$1/$2/")
        .replace(/nvim-treesitter\/nvim-treesitter\/(refs\/heads\/master|master)\//, `nvim-treesitter/nvim-treesitter/${commit}/`)
      const response = await fetch(pinned)
      if (!response.ok) throw new Error(`${response.status} ${pinned}`)
      const bytes = new Uint8Array(await response.arrayBuffer())
      const rel = `${dir}/${name}`
      await Bun.write(path.join(out, rel), bytes)
      files[rel] = { url: pinned, sha256: new Bun.CryptoHasher("sha256").update(bytes).digest("hex") }
      return rel
    }
    // opentui only reads highlights and injections; locals are dropped before loading.
    const queries = parser.queries as { highlights: string[]; injections?: string[] }
    return {
      filetype: parser.filetype,
      ...("aliases" in parser ? { aliases: parser.aliases } : {}),
      wasm: await save(parser.wasm, path.basename(new URL(parser.wasm).pathname)),
      queries: {
        highlights: await Promise.all(queries.highlights.map((url, i) => save(url, `highlights-${i}.scm`))),
        ...(queries.injections
          ? { injections: await Promise.all(queries.injections.map((url, i) => save(url, `injections-${i}.scm`))) }
          : {}),
      },
    }
  }),
)

await Bun.write(
  path.join(out, "parsers.json"),
  JSON.stringify({ nvimTreesitterCommit: commit, parsers, files }, null, 2) + "\n",
)
console.log(`${parsers.length} parsers, ${Object.keys(files).length} files, nvim-treesitter ${commit} -> ${out}`)

async function pinCommit() {
  const line = await Bun.$`git ls-remote https://github.com/nvim-treesitter/nvim-treesitter refs/heads/master`.text()
  const sha = line.split(/\s/)[0]
  if (!/^[0-9a-f]{40}$/.test(sha)) throw new Error(`cannot resolve nvim-treesitter master: ${line}`)
  return sha
}
