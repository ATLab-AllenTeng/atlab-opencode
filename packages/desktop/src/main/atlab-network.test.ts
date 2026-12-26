import { describe, expect, test } from "bun:test"
import { isLocalRequest } from "./atlab-network"

describe("atlab network guard", () => {
  test.each([
    "oc://renderer/index.html",
    "http://127.0.0.1:4096/session",
    "ws://localhost:4096/pty/1",
    "http://[::1]:4096/",
    "data:image/png;base64,AA==",
    "blob:oc://renderer/1",
  ])("allows %s", (url) => expect(isLocalRequest(url)).toBe(true))

  test.each([
    "https://opencode.ai/changelog.json",
    "https://app.opencode.ai/",
    "http://127.0.0.1.example.com/",
    "http://localhost@example.com/",
    "https://example.com/?u=http://127.0.0.1",
    "ftp://127.0.0.1/",
    "not a url",
  ])("blocks %s", (url) => expect(isLocalRequest(url)).toBe(false))
})
