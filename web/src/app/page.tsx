"use client";
import { useState, useEffect } from "react";
import { chooseSigner, signerType } from "@/lib/clients";
import CreateCircle from "@/components/CreateCircle";
import PoolCard from "@/components/PoolCard";
import { useEsusu } from "@/hooks/useEsusu";
import { formatDate, ngn, usd } from "@/lib/format";

export default function Home() {
  const {
    address,
    balance,
    circles,
    ngnPerUsd,
    loading,
    busy,
    error,
    join,
    pay,
    create,
    getTestMoney,
  } = useEsusu();
  const [showAdd, setShowAdd] = useState(false);
  const [copied, setCopied] = useState(false);
  const [signer, setSigner] = useState<"demo" | "metamask">("demo");
  useEffect(() => setSigner(signerType()), []);

  const mine = (a?: string) =>
    !!a && !!address && a.toLowerCase() === address.toLowerCase();
  const nextPayout = circles
    .filter((c) => c.status === 1 && mine(c.recipient) && c.endsAt)
    .sort((a, b) => a.endsAt! - b.endsAt!)[0];

  return (
    <main className="min-h-screen">
      <div className="ankara h-4 border-b-[3px] border-ink" />

      <div className="mx-auto max-w-4xl px-4 py-8">
        <header className="mb-8 flex flex-wrap items-end justify-between gap-3">
          <div>
            <h1 className="font-display text-5xl uppercase leading-none sm:text-6xl">
              Esusu Hub
            </h1>
            <p className="mt-2 inline-block brutal-sm bg-white px-3 py-1 text-xs font-bold uppercase tracking-widest">
              Esusu · Isusu · Adashe
            </p>
          </div>
          <span className="brutal-sm -rotate-2 bg-clay px-3 py-1 text-xs font-bold uppercase text-white">
            Test network
          </span>
          <div className="flex gap-2">
            <button
              onClick={() => chooseSigner("metamask")}
              className="brutal-sm press bg-gold px-3 py-1 text-xs font-bold uppercase"
            >
              {signer === "metamask" ? "MetaMask ✓" : "Sign in with MetaMask"}
            </button>
            {signer === "metamask" && (
              <button
                onClick={() => chooseSigner("demo")}
                className="brutal-sm press bg-white px-3 py-1 text-xs font-bold uppercase"
              >
                Demo wallet
              </button>
            )}
          </div>
        </header>

        {busy && (
          <div className="brutal-sm mb-4 bg-ink px-4 py-3 font-bold text-gold">
            {busy}
          </div>
        )}
        {error && (
          <div className="brutal-sm mb-4 bg-clay px-4 py-3 font-bold text-white">
            {error}
          </div>
        )}

        <section className="brutal bg-naija p-6 text-white">
          <p className="text-xs font-bold uppercase tracking-widest text-gold">
            Your balance
          </p>
          <p className="mt-1 font-display text-5xl leading-tight sm:text-6xl">
            {ngn(balance, ngnPerUsd)}
          </p>
          <p className="font-mono text-sm">{usd(balance)}</p>

          <div className="mt-5 flex flex-wrap items-center gap-5">
            <button
              onClick={() => setShowAdd(!showAdd)}
              className="brutal-sm press bg-gold px-5 py-2 font-bold uppercase text-ink"
            >
              Add money
            </button>
            <button
              onClick={() => getTestMoney()}
              disabled={!!busy}
              className="brutal-sm press bg-white px-5 py-2 font-bold uppercase text-ink"
            >
              Get $100 test money
            </button>
            <div className="brutal-sm -rotate-1 bg-paper px-3 py-2 text-sm font-bold text-ink">
              {nextPayout && nextPayout.endsAt ? (
                <>
                  Payout to you:{" "}
                  <span className="font-mono">
                    {formatDate(nextPayout.endsAt)}
                  </span>
                </>
              ) : (
                "No payout scheduled for you yet"
              )}
            </div>
          </div>

          {showAdd && address && (
            <div className="brutal-sm mt-5 bg-paper p-4 text-sm text-ink">
              <p className="font-bold">Demo: send test USDC to this address.</p>
              <p className="mt-2 break-all font-mono text-xs">{address}</p>
              <button
                className="brutal-sm press mt-3 bg-gold px-3 py-1 text-xs font-bold uppercase"
                onClick={() => {
                  navigator.clipboard.writeText(address);
                  setCopied(true);
                  setTimeout(() => setCopied(false), 1500);
                }}
              >
                {copied ? "Copied ✓" : "Copy address"}
              </button>
            </div>
          )}
        </section>

        <section className="mt-8">
          <CreateCircle ngnPerUsd={ngnPerUsd} busy={!!busy} onCreate={create} />
        </section>

        <section className="mt-10">
          <h2 className="mb-4 font-display text-3xl uppercase">Circles</h2>
          {loading ? (
            <p className="font-bold">
              {signer === "metamask"
                ? "Loading… if MetaMask is waiting, open it and approve the request."
                : "Loading…"}
            </p>
          ) : circles.length === 0 ? (
            <p className="font-bold">
              No circles yet. Start the first one above.
            </p>
          ) : (
            <div className="grid gap-6 sm:grid-cols-2">
              {circles.map((c) => (
                <PoolCard
                  key={c.id}
                  circle={c}
                  me={address}
                  ngnPerUsd={ngnPerUsd}
                  busy={!!busy}
                  onJoin={() => join(c.id)}
                  onPay={() => pay(c)}
                />
              ))}
            </div>
          )}
        </section>
      </div>

      <div className="ankara mt-10 h-4 border-t-[3px] border-ink" />
    </main>
  );
}
