const toNumber = (units: bigint) => Number(units) / 1e6; // USDC has 6 decimals

export const usd = (units: bigint) =>
  new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" }).format(
    toNumber(units),
  );

export const ngn = (units: bigint, ngnPerUsd: number) =>
  new Intl.NumberFormat("en-NG", {
    style: "currency",
    currency: "NGN",
    maximumFractionDigits: 0,
  }).format(toNumber(units) * ngnPerUsd);

export const shortAddr = (a: string) => `${a.slice(0, 6)}…${a.slice(-4)}`;

export const formatDate = (unixSeconds: number) =>
  new Date(unixSeconds * 1000).toLocaleString("en-NG", {
    dateStyle: "medium",
    timeStyle: "short",
  });

export function cycleLabel(seconds: number) {
  if (seconds < 86400) {
    const h = Math.round(seconds / 3600);
    return h === 1 ? "hour (demo)" : `${h} hours`;
  }
  const d = Math.round(seconds / 86400);
  if (d === 7) return "week";
  if (d === 30) return "month";
  return d === 1 ? "day" : `${d} days`;
}
