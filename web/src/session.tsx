// Who is signed in.

import { useQueryClient } from "@tanstack/react-query";
import { createContext, type ReactNode, useContext, useEffect, useState } from "react";
import { type User, restoreSession, signIn, signOut, whenSignedOut } from "./api/client";

type Session = {
  user: User | null;
  ready: boolean;
  signIn: (username: string, password: string) => Promise<void>;
  signOut: () => Promise<void>;
};

const SessionContext = createContext<Session | null>(null);

export function SessionProvider({ children }: { children: ReactNode }) {
  const cache = useQueryClient();
  const [user, setUser] = useState<User | null>(null);
  const [ready, setReady] = useState(false);

  useEffect(() => {
    whenSignedOut(() => {
      setUser(null);
      cache.clear(); // nothing of this user may stay in memory for the next one
    });
    restoreSession()
      .then(setUser)
      .catch(() => {})
      .finally(() => setReady(true));
  }, [cache]);

  const session: Session = {
    user,
    ready,
    signIn: async (username, password) => setUser(await signIn(username, password)),
    signOut,
  };
  return <SessionContext value={session}>{children}</SessionContext>;
}

export function useSession(): Session {
  const session = useContext(SessionContext);
  if (!session) throw new Error("useSession needs a SessionProvider");
  return session;
}

const ROLES = ["viewer", "analyst", "admin"] as const;

/** True when the signed-in user has this role or a higher one. The API checks this again for every request. */
export function useCan(role: (typeof ROLES)[number]): boolean {
  const { user } = useSession();
  return user !== null && ROLES.indexOf(user.role) >= ROLES.indexOf(role);
}
