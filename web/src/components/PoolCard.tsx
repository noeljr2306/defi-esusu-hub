"use client";
import type { Address } from "viem";
import type { Circle } from "@/hooks/useEsusu";
import { cycleLabel, formatDate, ngn, usd } from "@/lib/format";
import { useNow } from "@/hooks/useNow";

type Props = {
  circle: Circle;
  me?: Address;
  ngnPerUsd: number;
  busy: boolean;
  onJoin: () => void;
  onPay: () => void;
};

const accents = ["bg-gold", "bg-leaf", "bg-clay"];

export default function PoolCard({ circle: c, me, ngnPerUsd, busy, onJoin, onPay }: Props) {
  const open = c.status === 0;
  const active = c.status === 1;
  const done = c.status === 2;
  const pot = c.contribution * BigInt(c.maxMembers);
  const progress = open ? (c.memberCount / c.maxMembers) * 100 : done ? 100 : (c.currentCycle / c.maxMembers) * 100;
  const isMine = !!c.recipient && !!me && c.recipient.toLowerCase() === me.toLowerCase();

  // Derived from the live pot, so no extra contract call is needed.
  const paid = c.contribution > 0n ? Number(c.potNow / c.contribution) : 0;
  const waitingOn = Math.max(c.memberCount - paid, 0);
  const everyonePaid = active && waitingOn === 0;
  const now = useNow();
  const overdue = now > 0 && !!c.endsAt && now / 1000 > c.endsAt;

  const badge = open
    ? { text: `Open · ${c.memberCount}/${c.maxMembers} in`, style: "bg-gold" }
    : active
      ? { text: `Round ${c.currentCycle + 1}/${c.maxMembers}`, style: "bg-leaf" }
      : { text: "Done", style: "bg-white" };

  const status = everyonePaid
    ? overdue
      ? "Everyone has paid. Payout is on its way."
      : "Everyone has paid. Payout at the end of the round."
    : overdue
      ? `Round ended. Waiting for ${waitingOn} member${waitingOn === 1 ? "" : "s"} to pay.`
      : `${paid}/${c.memberCount} paid this round`;

  return (
    <div className="brutal overflow-hidden bg-white">
      <div className={`flex items-center justify-between border-b-[3px] border-ink px-4 py-3 ${accents[c.id % 3]}`}>
        <h3 className="font-display text-xl uppercase">Circle #{c.id}</h3>
        <span className={`brutal-sm px-3 py-1 text-xs font-bold uppercase ${badge.style}`}>{badge.text}</span>
      </div>

      <div className="p-5">
        <p className="text-sm font-medium">
          Everyone pays <span className="font-mono font-bold">{usd(c.contribution)}</span> every {cycleLabel(c.cycleDuration)}
          <span className="block font-mono text-xs opacity-70">≈ {ngn(c.contribution, ngnPerUsd)} each</span>
        </p>

        <div className="mt-4">
          <p className="text-xs font-bold uppercase tracking-widest opacity-60">Each payout</p>
          <p className="font-display text-4xl leading-tight">{ngn(pot, ngnPerUsd)}</p>
          <p className="font-mono text-sm">{usd(pot)}</p>
        </div>

        <div className="mt-4 h-5 border-[3px] border-ink bg-white">
          <div className="h-full border-r-[3px] border-ink bg-naija transition-all" style={{ width: `${progress}%` }} />
        </div>

        {active && c.endsAt && (
          <>
            <p className="mt-3 text-sm font-medium">
              Next payout goes to{" "}
              <span className={`px-1 font-bold ${isMine ? "bg-gold" : "bg-leaf"}`}>{isMine ? "YOU" : "another member"}</span>
              <span className="block font-mono text-xs">{formatDate(c.endsAt)}</span>
            </p>
            <p className="mt-2 text-sm font-bold">{status}</p>
            {c.potNow > 0n && (
              <p className="mt-1 font-mono text-xs opacity-70">In the pot now (with interest): {usd(c.potNow)}</p>
            )}
          </>
        )}

        <div className="mt-5">
          {done ? (
            <p className="font-bold">Everyone has been paid. 🎉</p>
          ) : !c.isMember && open ? (
            <button onClick={onJoin} disabled={busy} className="brutal press w-full bg-naija py-3 font-display text-lg uppercase text-white">
              Join this circle
            </button>
          ) : !c.isMember && active ? (
            <p className="text-sm font-bold opacity-70">This circle is full.</p>
          ) : c.isMember && open ? (
            <p className="text-sm font-bold">You&apos;re in. We start when the circle is full.</p>
          ) : c.isMember && active && !c.hasPaid ? (
            <button onClick={onPay} disabled={busy} className="brutal press w-full bg-gold py-3 font-display text-lg uppercase">
              Pay {usd(c.contribution)}
            </button>
          ) : c.isMember && active ? (
            <p className="inline-block brutal-sm bg-leaf px-3 py-1 text-sm font-bold">You&apos;ve paid this round ✓</p>
          ) : null}
        </div>
      </div>
    </div>
  );
}
