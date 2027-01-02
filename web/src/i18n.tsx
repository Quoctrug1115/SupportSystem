// All interface text comes from src/locales. To add a language, write another file with the same
// shape as en.ts and list it here. Rule names and advice come from the API in both languages.

import { createContext, type ReactNode, useContext, useEffect, useState } from "react";
import { en, type Texts } from "./locales/en";

const LANGUAGES = { en } satisfies Record<string, Texts>;
export type LanguageCode = keyof typeof LANGUAGES;
const SAVED = "messagesafe.language";

type I18n = { code: LanguageCode; t: Texts; codes: LanguageCode[]; change: (code: LanguageCode) => void };
const LanguageContext = createContext<I18n | null>(null);

export function LanguageProvider({ children }: { children: ReactNode }) {
  const [code, setCode] = useState<LanguageCode>(() => {
    const saved = localStorage.getItem(SAVED);
    return saved && saved in LANGUAGES ? (saved as LanguageCode) : "en";
  });
  useEffect(() => {
    document.documentElement.lang = code;
  }, [code]);
  const change = (next: LanguageCode) => {
    localStorage.setItem(SAVED, next);
    setCode(next);
  };
  return (
    <LanguageContext value={{ code, t: LANGUAGES[code], codes: Object.keys(LANGUAGES) as LanguageCode[], change }}>
      {children}
    </LanguageContext>
  );
}

export function useI18n(): I18n {
  const i18n = useContext(LanguageContext);
  if (!i18n) throw new Error("useI18n needs a LanguageProvider");
  return i18n;
}

export const useText = () => useI18n().t;
