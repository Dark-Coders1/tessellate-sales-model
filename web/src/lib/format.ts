const usdFormatter = new Intl.NumberFormat('en-GB', { style: 'currency', currency: 'USD', maximumFractionDigits: 0 });
const percentFormatter = new Intl.NumberFormat('en-GB', { style: 'percent', minimumFractionDigits: 1, maximumFractionDigits: 1 });

export function formatUsd(value: number): string {
  return usdFormatter.format(value);
}

export function formatPct(value: number): string {
  return percentFormatter.format(value);
}

const dateTimeFormatter = new Intl.DateTimeFormat('en-GB', { dateStyle: 'medium', timeStyle: 'short', timeZone: 'UTC' });

/** ISO timestamp as e.g. "2 Oct 2026, 03:14 UTC". */
export function formatDateTime(iso: string): string {
  return `${dateTimeFormatter.format(new Date(iso))} UTC`;
}
