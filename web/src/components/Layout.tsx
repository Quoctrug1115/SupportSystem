import { BookOpenCheck, FlaskConical, History, LockKeyhole, LogOut, Menu, MessagesSquare, ScanText, X } from "lucide-react";
import { type ReactNode, useEffect, useState } from "react";
import { NavLink, useLocation } from "react-router";
import { useI18n } from "../i18n";
import { useCan, useSession } from "../session";
import { cx } from "./ui";

export function Logo() {
  return (
    <span className="flex items-center gap-2.5 text-lg font-bold">
      <img src="/icon.svg" alt="" className="size-9" />
      MessageSafe
    </span>
  );
}

export function LanguageSwitch() {
  const { code, codes, change, t } = useI18n();
  if (codes.length < 2) return null;
  return (
    <div role="group" aria-label={t.nav.language} className="flex gap-1">
      {codes.map((each) => (
        <button
          key={each}
          type="button"
          aria-pressed={each === code}
          onClick={() => change(each)}
          className={cx("rounded-md px-2 py-1 text-xs font-bold uppercase", each === code ? "bg-brand text-white" : "text-soft hover:bg-brand-tint")}
        >
          {each}
        </button>
      ))}
    </div>
  );
}

export function Layout({ children }: { children: ReactNode }) {
  const { t } = useI18n();
  const { user, signOut } = useSession();
  const isAdmin = useCan("admin");
  const [open, setOpen] = useState(false);
  const { pathname } = useLocation();
  useEffect(() => {
    setOpen(false);
    window.scrollTo(0, 0);
  }, [pathname]);

  const links = [
    { to: "/", label: t.nav.scan, icon: ScanText },
    { to: "/samples", label: t.nav.samples, icon: MessagesSquare },
    { to: "/guide", label: t.nav.guide, icon: BookOpenCheck },
    { to: "/lab", label: t.nav.lab, icon: FlaskConical },
    { to: "/privacy", label: t.nav.privacy, icon: LockKeyhole },
    ...(isAdmin ? [{ to: "/audit", label: t.nav.audit, icon: History }] : []),
  ];

  return (
    <div className="lg:flex">
      <a href="#content" className="sr-only focus:not-sr-only focus:absolute focus:z-50 focus:bg-white focus:p-3">
        {t.nav.skip}
      </a>
      <header className="flex items-center justify-between border-b border-line bg-white px-4 py-3 lg:hidden">
        <Logo />
        <button type="button" aria-expanded={open} aria-controls="menu" aria-label={open ? t.nav.close : t.nav.open} onClick={() => setOpen(!open)} className="rounded-lg p-2 text-brand">
          {open ? <X /> : <Menu />}
        </button>
      </header>

      <aside
        id="menu"
        className={cx(
          "flex-col border-line bg-white px-4 py-5 max-lg:border-b lg:sticky lg:top-0 lg:flex lg:h-dvh lg:w-60 lg:shrink-0 lg:border-r",
          open ? "flex" : "hidden",
        )}
      >
        <div className="mb-6 px-1 max-lg:hidden">
          <Logo />
        </div>
        <nav aria-label={t.nav.main}>
          <p className="mb-2 px-3 text-xs font-bold text-soft">{t.nav.workspace}</p>
          <ul className="space-y-1">
            {links.map(({ to, label, icon: Icon }) => (
              <li key={to}>
                <NavLink
                  to={to}
                  end={to === "/"}
                  className={({ isActive }) =>
                    cx("flex items-center gap-3 rounded-lg px-3 py-2 font-medium", isActive ? "bg-brand-tint font-semibold text-brand" : "text-soft hover:bg-page hover:text-ink")
                  }
                >
                  <Icon className="size-[1.1rem]" aria-hidden />
                  {label}
                </NavLink>
              </li>
            ))}
          </ul>
        </nav>

        <div className="mt-auto space-y-4 pt-8">
          <LanguageSwitch />
          <div className="flex items-center justify-between gap-2 rounded-lg bg-page py-2 pr-1 pl-3">
            <div className="min-w-0 text-sm">
              <p className="truncate font-semibold">{user?.name}</p>
              <p className="text-soft">{user && t.role[user.role]}</p>
            </div>
            <button type="button" onClick={() => void signOut()} aria-label={t.nav.signOut} title={t.nav.signOut} className="rounded-lg p-2 text-soft hover:bg-white hover:text-ink">
              <LogOut className="size-4" aria-hidden />
            </button>
          </div>
          <div className="border-t border-line pt-3 text-sm">
            <p className="font-semibold">{t.nav.research}</p>
            <p className="text-soft">{t.nav.sandbox}</p>
          </div>
        </div>
      </aside>

      <main id="content" className="mx-auto w-full max-w-[88rem] min-w-0 flex-1 px-4 py-5 sm:px-6 lg:px-8">
        {children}
      </main>
    </div>
  );
}
