import { useEffect, useState } from 'react';
import { KpiTile } from '../components/KpiTile';
import { TrendChart } from '../components/TrendChart';
import type { SalesMonthlyFile } from '../lib/contract';
import { formatDateTime, formatPct, formatUsd } from '../lib/format';
import { filterByUnit, marginPct, revenueByMonth, totalRevenue, type UnitChoice } from '../lib/metrics';

const UNIT_OPTIONS: { value: UnitChoice; label: string }[] = [
  { value: 'GROUP', label: 'Group' },
  { value: 'RIDGEBACK', label: 'Ridgeback' },
  { value: 'WEXCOMBE', label: 'Wexcombe' },
];

export function SalesOverview() {
  const [salesData, setSalesData] = useState<SalesMonthlyFile | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [unit, setUnit] = useState<UnitChoice>('GROUP');

  useEffect(() => {
    fetch('/data/sales_monthly.json')
      .then((response) => {
        if (!response.ok) throw new Error(`HTTP ${response.status}`);
        return response.json();
      })
      .then((data: SalesMonthlyFile) => {
        if (!data || !Array.isArray(data.rows) || typeof data.data_loaded_at !== 'string') {
          throw new Error('the data file is not in the expected format');
        }
        setSalesData(data);
      })
      .catch((err: unknown) => setError(err instanceof Error ? err.message : String(err)));
  }, []);

  if (error) {
    return (
      <div className="page">
        <h1>Group sales</h1>
        <p role="alert" className="state state-error">Could not load sales data ({error}).</p>
      </div>
    );
  }

  if (!salesData) {
    return (
      <div className="page">
        <h1>Group sales</h1>
        <p role="status" className="state">Loading sales data…</p>
      </div>
    );
  }

  if (salesData.rows.length === 0) {
    return (
      <div className="page">
        <h1>Group sales</h1>
        <p role="status" className="state">There is no sales data to show yet.</p>
      </div>
    );
  }

  const rows = filterByUnit(salesData.rows, unit);
  const monthlyRevenue = revenueByMonth(rows);
  const unitLabel = UNIT_OPTIONS.find((option) => option.value === unit)!.label;

  return (
    <div className="page">
      <h1>{unitLabel} sales</h1>
      <div className="page-meta">
        <label>
          Company{' '}
          <select value={unit} onChange={(event) => setUnit(event.target.value as UnitChoice)}>
            {UNIT_OPTIONS.map((option) => (
              <option key={option.value} value={option.value}>
                {option.label}
              </option>
            ))}
          </select>
        </label>
        <span>
          Period: {monthlyRevenue[0]?.month} to {monthlyRevenue[monthlyRevenue.length - 1]?.month}
        </span>
        <span>Data loaded: {formatDateTime(salesData.data_loaded_at)}</span>
      </div>
      <div className="kpi-row">
        <KpiTile label={`${unitLabel} revenue`} value={formatUsd(totalRevenue(rows))} />
        <KpiTile label="Gross margin" value={formatPct(marginPct(rows))} />
      </div>
      <p className="note">Gross margin leaves out Wexcombe non-stock (NS) lines, which have no cost.</p>
      {rows.some((row) => row.fx_unconfirmed) && (
        <p className="note">
          Wexcombe GBP rates from May 2026 are estimated or not yet confirmed by finance, so those USD figures may change.
        </p>
      )}
      <TrendChart points={monthlyRevenue} />
    </div>
  );
}
