import { companyText } from "@/atlab"
import { DialogBody, DialogHeader, DialogTitle, DialogV2 } from "@opencode-ai/ui/v2/dialog-v2"
import { useLanguage } from "@/context/language"

// [atlab] Company build: shown in place of every dialog that connects another AI provider, whichever button opened it.
export function DialogCompanyProvider() {
  const language = useLanguage()

  return (
    <DialogV2 fit>
      <DialogHeader closeLabel={language.t("common.close")}>
        <DialogTitle>{companyText(language.locale()).providerTitle}</DialogTitle>
      </DialogHeader>
      <DialogBody class="px-5 pb-5">
        <p class="text-[13px] leading-5 text-v2-text-text-base">{companyText(language.locale()).providerDescription}</p>
      </DialogBody>
    </DialogV2>
  )
}
