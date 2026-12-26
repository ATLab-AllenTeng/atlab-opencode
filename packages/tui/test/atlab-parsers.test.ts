import path from "path"
import { describe, expect, test } from "bun:test"
import { localParsers } from "../src/atlab-parsers"
import { tmpdir } from "./fixture/fixture"

const writeManifest = (dir: string, parsers: unknown[]) =>
  Bun.write(path.join(dir, "parsers.json"), JSON.stringify({ parsers }))

describe("atlab local parsers", () => {
  test("no parsers folder means no extra parsers", async () => {
    await using tmp = await tmpdir()
    expect(localParsers(path.join(tmp.path, "missing"))).toEqual([])
  })

  test("resolves manifest paths inside the parsers folder", async () => {
    await using tmp = await tmpdir()
    await Bun.write(path.join(tmp.path, "python", "tree-sitter-python.wasm"), "wasm")
    await Bun.write(path.join(tmp.path, "python", "highlights-0.scm"), "(identifier) @variable")
    await writeManifest(tmp.path, [
      {
        filetype: "python",
        wasm: "python/tree-sitter-python.wasm",
        queries: { highlights: ["python/highlights-0.scm"] },
      },
    ])

    expect(localParsers(tmp.path)).toEqual([
      {
        filetype: "python",
        wasm: path.join(tmp.path, "python", "tree-sitter-python.wasm"),
        queries: { highlights: [path.join(tmp.path, "python", "highlights-0.scm")] },
      },
    ])
  })

  test("drops parsers that point at URLs, outside the folder, or missing files", async () => {
    await using tmp = await tmpdir()
    await Bun.write(path.join(tmp.path, "c", "tree-sitter-c.wasm"), "wasm")
    await Bun.write(path.join(tmp.path, "outside.scm"), "")
    await writeManifest(tmp.path, [
      { filetype: "url", wasm: "https://github.com/x/y.wasm", queries: { highlights: [] } },
      { filetype: "escape", wasm: "c/tree-sitter-c.wasm", queries: { highlights: ["../outside.scm"] } },
      { filetype: "missing", wasm: "c/tree-sitter-c.wasm", queries: { highlights: ["c/highlights-0.scm"] } },
    ])

    expect(localParsers(tmp.path)).toEqual([])
  })
})
