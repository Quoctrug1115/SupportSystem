import { useMutation } from "@tanstack/react-query";
import { type FormEvent, useState } from "react";
import { LanguageSwitch, Logo } from "../components/Layout";
import { Button, FIELD, Field, Problem } from "../components/ui";
import { useText } from "../i18n";
import { useSession } from "../session";

export function Login() {
  const t = useText();
  const { signIn } = useSession();
  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const login = useMutation({ mutationFn: () => signIn(username.trim(), password) });
  const submit = (event: FormEvent) => {
    event.preventDefault();
    login.mutate();
  };
  return (
    <main className="mx-auto flex min-h-dvh max-w-sm flex-col justify-center px-5 py-10">
      <div className="mb-8 flex items-center justify-between">
        <Logo />
        <LanguageSwitch />
      </div>
      <h1 className="text-2xl font-bold tracking-tight">{t.login.title}</h1>
      <p className="mt-2 mb-6 text-soft">{t.login.text}</p>
      <form onSubmit={submit} className="space-y-4">
        <Field label={t.login.username}>
          <input className={`${FIELD} h-11 bg-white`} value={username} onChange={(e) => setUsername(e.target.value)} autoComplete="username" autoCapitalize="none" required autoFocus />
        </Field>
        <Field label={t.login.password}>
          <input className={`${FIELD} h-11 bg-white`} type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" required />
        </Field>
        <Problem error={login.error} />
        <Button type="submit" kind="primary" busy={login.isPending} className="h-11 w-full">
          {t.login.action}
        </Button>
      </form>
      <p className="mt-6 text-sm text-soft">{t.login.accounts}</p>
    </main>
  );
}
