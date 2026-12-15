import { useEffect, useState } from 'react';
import { KpiTile } from '../components/KpiTile';
import { TrendChart } from '../components/TrendChart';
import type { MonthlySalesRow, SalesMonthlyFile } from '../lib/contract';
import { formatPct, formatUsd } from '../lib/format';
import { marginPct, revenueByMonth, totalRevenue } from '../lib/metrics';

export function SalesOverview() {
  const [rows, setRows] = useState<MonthlySalesRow[]>([]);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    fetch('/data/sales_monthly.json')
      .then((response) => {
        if (!response.ok) throw new Error(`HTTP ${response.status}`);
        return response.json();
      })
      .then((file: SalesMonthlyFile) => setRows(file.rows))
      .catch((e: unknown) => setError(e instanceof Error ? e.message : String(e)));
  }, []);

  if (error) {
    return (
      <div className="page">
        <h1>Group sales</h1>
        <p role="alert">Could not load sales data ({error}).</p>
      </div>
    );
  }

  return (
    <div className="page">
      <h1>Group sales</h1>
      <div className="kpi-row">
        <KpiTile label="Group revenue" value={formatUsd(totalRevenue(rows))} />
        <KpiTile label="Gross margin" value={formatPct(marginPct(rows))} />
      </div>
      <TrendChart points={revenueByMonth(rows)} />
    </div>
  );
}
