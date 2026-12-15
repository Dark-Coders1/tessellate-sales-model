import { SalesOverview } from './pages/SalesOverview';

export function App() {
  return (
    <div className="shell">
      <header className="shell-header">
        <span className="shell-brand">Tessellate Scientific Group</span>
        <span className="shell-section">Sales overview</span>
      </header>
      <main className="shell-main">
        <SalesOverview />
      </main>
    </div>
  );
}
