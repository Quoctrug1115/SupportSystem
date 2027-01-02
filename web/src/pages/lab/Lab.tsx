import { Navigate, NavLink, Route, Routes } from "react-router";
import { cx, PageTitle } from "../../components/ui";
import { useText } from "../../i18n";
import { Examples } from "./Examples";
import { Results } from "./Results";
import { Simulation } from "./Simulation";

export default function Lab() {
  const t = useText();
  const tabs = [
    ["/lab", t.lab.results],
    ["/lab/simulation", t.lab.simulation],
    ["/lab/examples", t.lab.examples],
  ] as const;
  return (
    <>
      <PageTitle title={t.lab.title} />
      <nav aria-label={t.lab.title} className="mb-4 flex flex-wrap gap-1 border-b border-line">
        {tabs.map(([to, name]) => (
          <NavLink
            key={to}
            to={to}
            end
            className={({ isActive }) => cx("-mb-px border-b-2 px-2 py-2 font-semibold max-sm:text-sm sm:px-3", isActive ? "border-brand text-brand" : "border-transparent text-soft hover:text-ink")}
          >
            {name}
          </NavLink>
        ))}
      </nav>
      <Routes>
        <Route index element={<Results />} />
        <Route path="simulation" element={<Simulation />} />
        <Route path="examples" element={<Examples />} />
        <Route path="*" element={<Navigate to="/lab" replace />} />
      </Routes>
    </>
  );
}
