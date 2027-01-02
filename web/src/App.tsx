import { lazy, Suspense } from "react";
import { Navigate, Route, Routes } from "react-router";
import { Layout } from "./components/Layout";
import { Loading } from "./components/ui";
import { Audit } from "./pages/Audit";
import { Guide } from "./pages/Guide";
import { Login } from "./pages/Login";
import { Privacy } from "./pages/Privacy";
import { Samples } from "./pages/Samples";
import { Scan } from "./pages/Scan";
import { useCan, useSession } from "./session";

// The charts are large, so they are only loaded when this page is opened.
const Lab = lazy(() => import("./pages/lab/Lab"));

export function App() {
  const { user, ready } = useSession();
  const isAdmin = useCan("admin");
  if (!ready) return <div className="p-8"><Loading /></div>;
  if (!user) return <Login />;
  return (
    <Layout>
      <Suspense fallback={<Loading />}>
        <Routes>
          <Route path="/" element={<Scan />} />
          <Route path="/samples" element={<Samples />} />
          <Route path="/guide" element={<Guide />} />
          <Route path="/lab/*" element={<Lab />} />
          <Route path="/privacy" element={<Privacy />} />
          {isAdmin && <Route path="/audit" element={<Audit />} />}
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </Suspense>
    </Layout>
  );
}
