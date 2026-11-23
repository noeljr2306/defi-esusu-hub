"use client";
import { useState } from "react";
import { ngn } from "@/lib/format";

type Props = {
  ngnPerUsd: number;
  busy: boolean;
  onCreate: (amountUsd: string, everySeconds: number, members: number) => void;
};

const field =
  "mt-1 w-full border-[3px] border-ink bg-white px-3 py-2 font-bold focus:bg-leaf focus:outline-none";

export default function CreateCircle({ ngnPerUsd, busy, onCreate }: Props) {
  const [amount, setAmount] = useState("10");
  const [every, setEvery] = useState(604800);
  const [members, setMembers] = useState(3);

  const valid = Number(amount) > 0 && members >= 2 && members <= 50;
  const units = valid ? BigInt(Math.round(Number(amount) * 1e6)) : 0n;

  return (
    <form
      className="brutal bg-gold p-5"
      onSubmit={(e) => {
        e.preventDefault();
        if (valid) onCreate(amount, every, members);
      }}
    >
      <h2 className="font-display text-2xl uppercase">Start a circle</h2>
      <div className="mt-4 grid gap-4 sm:grid-cols-3">
        <label className="text-xs font-bold uppercase tracking-wide">
          Each person pays (USD)
          <input type="number" min="1" step="1" value={amount} onChange={(e) => setAmount(e.target.value)} className={field} />
          {valid && <span className="mt-1 block font-mono normal-case opacity-70">≈ {ngn(units, ngnPerUsd)}</span>}
        </label>
        <label className="text-xs font-bold uppercase tracking-wide">
          How often
          <select value={every} onChange={(e) => setEvery(Number(e.target.value))} className={field}>
            <option value={604800}>Weekly</option>
            <option value={2592000}>Monthly</option>
            <option value={3600}>Hourly (demo)</option>
          </select>
        </label>
        <label className="text-xs font-bold uppercase tracking-wide">
          People in the circle
          <input type="number" min="2" max="50" value={members} onChange={(e) => setMembers(Number(e.target.value))} className={field} />
        </label>
      </div>
      <button
        type="submit"
        disabled={busy || !valid}
        className="brutal press mt-5 w-full bg-naija py-3 font-display text-lg uppercase text-white"
      >
        Start circle
      </button>
    </form>
  );
}