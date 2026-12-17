import { NextRequest, NextResponse } from "next/server";

// Only the JSON-RPC methods the app needs. Anything else is refused.
const ALLOWED = new Set([
  "eth_chainId",
  "eth_supportedEntryPoints",
  "eth_estimateUserOperationGas",
  "eth_sendUserOperation",
  "eth_getUserOperationByHash",
  "eth_getUserOperationReceipt",
  "pm_getPaymasterStubData",
  "pm_getPaymasterData",
  "pm_sponsorUserOperation",
  "pimlico_getUserOperationGasPrice",
  "pimlico_getUserOperationStatus",
]);

export async function POST(req: NextRequest) {
  const key = process.env.PIMLICO_API_KEY;
  if (!key) return NextResponse.json({ error: "Server not configured" }, { status: 500 });

  const body = await req.json();
  const calls = Array.isArray(body) ? body : [body];
  const blocked = calls.find((c) => typeof c?.method !== "string" || !ALLOWED.has(c.method));
  if (blocked) {
    return NextResponse.json({ error: `Method not allowed: ${String(blocked?.method)}` }, { status: 400 });
  }

  const upstream = await fetch(`https://api.pimlico.io/v2/sepolia/rpc?apikey=${key}`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify(body),
  });
  return new NextResponse(await upstream.text(), {
    status: upstream.status,
    headers: { "content-type": "application/json" },
  });
}
