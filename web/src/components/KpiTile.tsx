interface KpiTileProps {
  label: string;
  value: string;
}

export function KpiTile({ label, value }: KpiTileProps) {
  return (
    <div className="kpi-tile">
      <div className="kpi-label">{label}</div>
      <div className="kpi-value">{value}</div>
    </div>
  );
}
