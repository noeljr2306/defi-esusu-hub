import { NextResponse } from "next/server";

export async function GET() {
  const fallback = Number(process.env.NGN_PER_USD_FALLBACK ?? 1500);
  try {
    const res = await fetch("https://open.er-api.com/v6/latest/USD", {
      next: { revalidate: 3600 },
    });
    const data = await res.json();
    const rate = Number(data?.rates?.NGN);
    if (rate > 0) return NextResponse.json({ ngnPerUsd: rate, source: "live" });
  } catch {
    // fall through to the fallback rate
  }
  return NextResponse.json({ ngnPerUsd: fallback, source: "fallback" });
}
