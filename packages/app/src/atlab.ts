// [atlab] Company build switch for the shared GUI. Hides what only makes sense for the public product: connecting other
// AI providers, official updates and release notes, and links to the public feedback form.
export const COMPANY_BUILD: boolean = true

// Company-only text lives here instead of the upstream dictionaries, whose parity test would need it in every locale.
const text = {
  en: {
    providerTitle: "Models are managed by your company",
    providerDescription:
      "This version only uses the company gateway. If no models are listed, the company configuration is missing on this computer. Contact IT.",
  },
  zht: {
    providerTitle: "模型由公司統一設定",
    providerDescription: "此版本只能使用公司 Gateway。如果看不到任何模型，表示這台電腦缺少公司設定檔，請聯絡 IT。",
  },
}

export function companyText(locale: string) {
  return locale === "zht" ? text.zht : text.en
}
