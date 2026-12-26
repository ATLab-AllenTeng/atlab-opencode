type Channel = "dev" | "beta" | "prod"
const raw = import.meta.env.OPENCODE_CHANNEL
export const CHANNEL: Channel = raw === "dev" || raw === "beta" || raw === "prod" ? raw : "dev"

// [atlab] Company build: never check for, download or install official releases, OpenCode 2 included.
export const UPDATER_ENABLED: boolean = false
