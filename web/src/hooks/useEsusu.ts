"use client";
import { useCallback, useEffect, useState } from "react";
import { encodeFunctionData, parseUnits, type Address, type Hex } from "viem";
import { smartClient, publicClient } from "@/lib/clients";
import { HUB, USDC, erc20Abi, hubAbi } from "@/lib/config";

export type Circle = {
  id: number;
  contribution: bigint;
  cycleDuration: number;
  maxMembers: number;
  memberCount: number;
  currentCycle: number;
  status: number; // 0 open, 1 active, 2 completed
  isMember: boolean;
  hasPaid: boolean;
  recipient?: Address;
  endsAt?: number;
  potNow: bigint;
};

async function loadCircle(id: bigint, me: Address): Promise<Circle> {
  const [pool, isMember, potNow] = await Promise.all([
    publicClient.readContract({
      address: HUB,
      abi: hubAbi,
      functionName: "getPool",
      args: [id],
    }),
    publicClient.readContract({
      address: HUB,
      abi: hubAbi,
      functionName: "isMember",
      args: [id, me],
    }),
    publicClient.readContract({
      address: HUB,
      abi: hubAbi,
      functionName: "poolBalance",
      args: [id],
    }),
  ]);

  let recipient: Address | undefined;
  let endsAt: number | undefined;
  let hasPaid = false;
  if (pool.status === 1) {
    const [r, e, h] = await Promise.all([
      publicClient.readContract({
        address: HUB,
        abi: hubAbi,
        functionName: "currentRecipient",
        args: [id],
      }),
      publicClient.readContract({
        address: HUB,
        abi: hubAbi,
        functionName: "cycleEndTime",
        args: [id],
      }),
      publicClient.readContract({
        address: HUB,
        abi: hubAbi,
        functionName: "hasContributed",
        args: [id, me],
      }),
    ]);
    recipient = r;
    endsAt = Number(e);
    hasPaid = h;
  }

  return {
    id: Number(id),
    contribution: pool.contribution,
    cycleDuration: pool.cycleDuration,
    maxMembers: pool.maxMembers,
    memberCount: pool.memberCount,
    currentCycle: pool.currentCycle,
    status: pool.status,
    isMember,
    hasPaid,
    recipient,
    endsAt,
    potNow,
  };
}

function friendly(e: unknown) {
  console.error(e); // technical details stay in the console, not in front of users
  const msg = e instanceof Error ? e.message : "";
  if (/already pending|rejected|denied/i.test(msg))
    return "Open MetaMask and approve the connection, then reload.";
  if (/exceeds balance|insufficient/i.test(msg))
    return "Your balance is too low. Add money and try again.";
  return "That didn't go through. Please try again in a moment.";
}

export function useEsusu() {
  const [address, setAddress] = useState<Address>();
  const [balance, setBalance] = useState(BigInt(0));
  const [circles, setCircles] = useState<Circle[]>([]);
  const [ngnPerUsd, setRate] = useState(1500);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const refresh = useCallback(async () => {
    const client = await smartClient();
    const me = client.account.address;
    setAddress(me);

    const [bal, count] = await Promise.all([
      publicClient.readContract({
        address: USDC,
        abi: erc20Abi,
        functionName: "balanceOf",
        args: [me],
      }),
      publicClient.readContract({
        address: HUB,
        abi: hubAbi,
        functionName: "poolCount",
      }),
    ]);
    setBalance(bal);

    const total = Number(count);
    const first = Math.max(1, total - 11); // show the 12 newest circles
    const ids = Array.from({ length: total - first + 1 }, (_, i) =>
      BigInt(first + i),
    );
    const list = await Promise.all(ids.map((id) => loadCircle(id, me)));
    setCircles(list.reverse());
    setLoading(false);
  }, []);

  useEffect(() => {
    // eslint-disable-next-line react-hooks/set-state-in-effect -- async data load; state is set after awaits
    refresh().catch((e) => {
      setError(friendly(e));
      setLoading(false);
    });
    fetch("/api/rate")
      .then((r) => r.json())
      .then((d) => d.ngnPerUsd && setRate(d.ngnPerUsd))
      .catch(() => {});
    const t = setInterval(() => refresh().catch(() => {}), 30_000);
    return () => clearInterval(t);
  }, [refresh]);

  const run = useCallback(
    async (label: string, calls: { to: Address; data: Hex }[]) => {
      setBusy(label);
      setError(null);
      try {
        const client = await smartClient();
        const hash = await client.sendUserOperation({ calls });
        await client.waitForUserOperationReceipt({ hash });
        await refresh();
      } catch (e) {
        setError(friendly(e));
      } finally {
        setBusy(null);
      }
    },
    [refresh],
  );

  const join = (id: number) =>
    run("Joining circle…", [
      {
        to: HUB,
        data: encodeFunctionData({
          abi: hubAbi,
          functionName: "joinPool",
          args: [BigInt(id)],
        }),
      },
    ]);

  // One tap: exact-amount approval + payment in a single batch.
  const pay = (c: Circle) =>
    run("Sending your payment…", [
      {
        to: USDC,
        data: encodeFunctionData({
          abi: erc20Abi,
          functionName: "approve",
          args: [HUB, c.contribution],
        }),
      },
      {
        to: HUB,
        data: encodeFunctionData({
          abi: hubAbi,
          functionName: "contribute",
          args: [BigInt(c.id)],
        }),
      },
    ]);

  const create = (amountUsd: string, everySeconds: number, members: number) =>
    run("Starting your circle…", [
      {
        to: HUB,
        data: encodeFunctionData({
          abi: hubAbi,
          functionName: "createPool",
          args: [USDC, parseUnits(amountUsd, 6), everySeconds, members],
        }),
      },
    ]);
  const getTestMoney = () =>
    address &&
    run("Adding test money…", [
      {
        to: USDC,
        data: encodeFunctionData({
          abi: erc20Abi,
          functionName: "mint",
          args: [address, 100_000_000n],
        }),
      },
    ]);

  return {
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
  };
}
