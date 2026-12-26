// [atlab] Windows installer of the company build. Extends the upstream config with its own identity and no update feed.
// Run through atlab/package-desktop-windows.sh, which prepares ATLAB_DESKTOP_FILES (rg.exe, licenses) and the version.
import type { Configuration } from "electron-builder"
import base from "./electron-builder.config"

export const appId = "com.atlab.opencode.desktop"

const {
  publish: _publish,
  protocols: _protocols,
  mac: _mac,
  dmg: _dmg,
  linux: _linux,
  deb: _deb,
  rpm: _rpm,
  ...shared
} = base as Configuration

const config: Configuration = {
  ...shared,
  appId,
  productName: "ATLab OpenCode",
  artifactName: "atlab-opencode-desktop-${version}-windows-${arch}.${ext}",
  extraMetadata: {
    name: "atlab-opencode-desktop",
    version: process.env.OPENCODE_VERSION,
    author: { name: "ATLab" },
    homepage: "",
  },
  publish: null,
  // Everything the main process needs is either bundled into out/ or a Windows x64 binary.
  files: [
    "out/**/*",
    "resources/**/*",
    "!resources/opencode-cli*",
    "!**/node_modules/@lydell/node-pty-{darwin,linux}-*/**",
    "!**/node_modules/@lydell/node-pty-win32-arm64/**",
    "!**/node_modules/@parcel/watcher-{darwin,linux}-*/**",
    "!**/node_modules/@parcel/watcher-win32-arm64/**",
    "!**/node_modules/@msgpackr-extract/msgpackr-extract-{darwin,linux}-*/**",
  ],
  extraResources: [],
  electronLanguages: ["en-US", "zh-TW"],
  // Next to the executable, where RipgrepBinary looks for it.
  extraFiles: process.env.ATLAB_DESKTOP_FILES ? [{ from: process.env.ATLAB_DESKTOP_FILES, to: "." }] : [],
  // The native modules ship prebuilt; rebuilding them needs a Windows toolchain.
  npmRebuild: false,
  win: {
    icon: "resources/icons/icon.ico",
    target: [{ target: "nsis", arch: ["x64"] }],
  },
  nsis: {
    ...shared.nsis,
    shortcutName: "ATLab OpenCode",
    differentialPackage: false,
  },
}

export default config
