import { NextRequest, NextResponse } from "next/server";

const ALLOWED = /^(eth_|pm_|pimlico_)/;

export async function POST(req: NextRequest) {
  const key = process.env.PIMLICO_API_KEY;
  if (!key)
    return NextResponse.json(
      { error: "Server not configured" },
      { status: 500 },
    );

  const body = await req.json();
  const calls = Array.isArray(body) ? body : [body];
  if (
    !calls.every((c) => typeof c?.method === "string" && ALLOWED.test(c.method))
  ) {
    return NextResponse.json({ error: "Method not allowed" }, { status: 400 });
  }

  const upstream = await fetch(
    `https://api.pimlico.io/v2/sepolia/rpc?apikey=${key}`,
    {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(body),
    },
  );
  return new NextResponse(await upstream.text(), {
    status: upstream.status,
    headers: { "content-type": "application/json" },
  });
}
