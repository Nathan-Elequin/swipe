"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import type { StoryboardDoc } from "@/lib/types";

export function useBoard() {
  const [doc, setDoc] = useState<StoryboardDoc | null>(null);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const pending = useRef<StoryboardDoc | null>(null);

  const reload = useCallback(async () => {
    const res = await fetch("/api/board", { cache: "no-store" });
    if (!res.ok) throw new Error("Failed to load board");
    const data = (await res.json()) as StoryboardDoc;
    setDoc(data);
    return data;
  }, []);

  useEffect(() => {
    reload().catch((e) => setError(String(e)));
  }, [reload]);

  const persist = useCallback(async (next: StoryboardDoc, label = "edit") => {
    setSaving(true);
    setError(null);
    try {
      const res = await fetch("/api/board", {
        method: "PUT",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ doc: next, label }),
      });
      if (!res.ok) throw new Error("Save failed");
      const saved = (await res.json()) as StoryboardDoc;
      setDoc(saved);
      return saved;
    } catch (e) {
      setError(String(e));
      throw e;
    } finally {
      setSaving(false);
    }
  }, []);

  const updateLocal = useCallback(
    (next: StoryboardDoc, label = "edit") => {
      setDoc(next);
      pending.current = next;
      if (timer.current) clearTimeout(timer.current);
      timer.current = setTimeout(() => {
        if (pending.current) {
          void persist(pending.current, label);
          pending.current = null;
        }
      }, 450);
    },
    [persist],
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
  }, []);

  return { doc, setDoc: updateLocal, persist, flush, undo, reload, saving, error };
}
