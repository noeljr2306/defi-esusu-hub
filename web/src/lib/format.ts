export function usd(amount: bigint) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  }).format(Number(amount) / 1e6);
}

export function ngn(amount: bigint, ngnPerUsd: number) {
  const usdValue = Number(amount) / 1e6;
  const ngnValue = usdValue * ngnPerUsd;
  return new Intl.NumberFormat("en-NG", {
    style: "currency",
    currency: "NGN",
    minimumFractionDigits: 0,
    maximumFractionDigits: 0,
  }).format(ngnValue);
}

export function formatDate(ts: number) {
  return new Date(ts * 1000).toLocaleDateString("en-US", {
    month: "short",
    day: "numeric",
    year: "numeric",
  });
}

export function cycleLabel(seconds: number) {
  const days = seconds / 86400;
  if (days >= 28) {
    const months = Math.round(days / 30);
    return `every ${months} month${months > 1 ? "s" : ""}`;
  }
  if (days >= 7) {
    const weeks = Math.round(days / 7);
    return `every ${weeks} week${weeks > 1 ? "s" : ""}`;
  }
  return `every ${Math.round(days)} day${Math.round(days) > 1 ? "s" : ""}`;
}
