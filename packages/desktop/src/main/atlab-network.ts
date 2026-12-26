// [atlab] Company build: the window may only talk to the app itself and to the local server. Model traffic leaves from the
// local server process, which the managed config limits to the company Gateway.
const localProtocols = new Set(["oc:", "file:", "data:", "blob:", "devtools:", "about:"])
const networkProtocols = new Set(["http:", "https:", "ws:", "wss:"])
const localHosts = new Set(["127.0.0.1", "localhost", "[::1]"])

export function isLocalRequest(value: string) {
  if (!URL.canParse(value)) return false
  const url = new URL(value)
  if (localProtocols.has(url.protocol)) return true
  return networkProtocols.has(url.protocol) && localHosts.has(url.hostname)
}
