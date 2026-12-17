"use client";
import { useEffect, useState } from "react";

/** Current time in ms, refreshed on a timer. Returns 0 until the first tick. */
export function useNow(ms = 15000) {
  const [now, setNow] = useState(0);
  useEffect(() => {
    const tick = () => setNow(Date.now());
    const first = setTimeout(tick, 0);
    const timer = setInterval(tick, ms);
    return () => {
      clearTimeout(first);
      clearInterval(timer);
    };
  }, [ms]);
  return now;
}
