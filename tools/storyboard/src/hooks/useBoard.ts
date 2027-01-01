"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { buildSeedDoc } from "@/lib/seed-data";
import type { StoryboardDoc } from "@/lib/types";

export function useBoard() {
  const [doc, setDoc] = useState<StoryboardDoc | null>(null);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [readOnly, setReadOnly] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const pending = useRef<StoryboardDoc | null>(null);

  const reload = useCallback(async () => {
    const res = await fetch("/api/board", { cache: "no-store" });
    if (!res.ok) {
      const detail = await res.text().catch(() => "");
      throw new Error(
        `Failed to load board (${res.status})${detail ? `: ${detail.slice(0, 120)}` : ""}`,
      );
    }
    const data = (await res.json()) as StoryboardDoc;
    setDoc(data);
    setReadOnly(false);
    setError(null);
    return data;
  }, []);

  const loadOrFallback = useCallback(async () => {
    try {
      return await reload();
    } catch (e) {
      // Degrade: show full seeded board so the page is usable, mark read-only.
      const seed = buildSeedDoc();
      setDoc(seed);
      setReadOnly(true);
      setError(
        `${String(e)}. Showing a local seeded copy (read-only). Tap Retry to reconnect to the shared board.`,
      );
      return seed;
    }
  }, [reload]);

  useEffect(() => {
    void loadOrFallback();
  }, [loadOrFallback]);

  const persist = useCallback(
    async (next: StoryboardDoc, label = "edit") => {
      if (readOnly) {
        setDoc(next);
        setError(
          "Shared board is offline — changes stay on this device until Retry succeeds.",
        );
        return next;
      }
      setSaving(true);
      setError(null);
      try {
        const res = await fetch("/api/board", {
          method: "PUT",
          headers: { "content-type": "application/json" },
          body: JSON.stringify({ doc: next, label }),
        });
        if (!res.ok) throw new Error(`Save failed (${res.status})`);
        const saved = (await res.json()) as StoryboardDoc;
        setDoc(saved);
        return saved;
      } catch (e) {
        setError(String(e));
        throw e;
      } finally {
        setSaving(false);
      }
    },
    [readOnly],
  );

  const updateLocal = useCallback(
    (next: StoryboardDoc, label = "edit") => {
      setDoc(next);
      if (readOnly) {
        setError(
          "Shared board is offline — changes stay on this device until Retry succeeds.",
        );
        return;
      }
      pending.current = next;
      if (timer.current) clearTimeout(timer.current);
      timer.current = setTimeout(() => {
        if (pending.current) {
          void persist(pending.current, label);
          pending.current = null;
        }
      }, 450);
    },
    [persist, readOnly],
  );

  const flush = useCallback(async () => {
    if (timer.current) clearTimeout(timer.current);
    if (pending.current) {
      const n = pending.current;
      pending.current = null;
      return persist(n, "flush");
    }
    return doc;
  }, [doc, persist]);

  const undo = useCallback(async () => {
    if (readOnly) {
      setError("Undo needs the shared board — tap Retry first.");
      return doc;
    }
    setSaving(true);
    try {
      const res = await fetch("/api/board", {
        method: "PUT",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ undo: true }),
      });
      if (!res.ok) throw new Error("Nothing to undo");
      const saved = (await res.json()) as StoryboardDoc;
      setDoc(saved);
      return saved;
    } finally {
      setSaving(false);
    }
  }, [doc, readOnly]);

  const retry = useCallback(async () => {
    setError(null);
    return loadOrFallback();
  }, [loadOrFallback]);

  return {
    doc,
    setDoc: updateLocal,
    persist,
    flush,
    undo,
    reload: retry,
    saving,
    error,
    readOnly,
  };
}
