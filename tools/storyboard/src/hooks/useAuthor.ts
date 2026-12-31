"use client";

import { useEffect, useMemo, useState } from "react";
import type { CommentAuthor } from "@/lib/types";

const KEY = "spin-storyboard-author-override";

export type AuthorOverride = "auto" | "Nathan" | "Annie";

function mapKnownName(name: string): CommentAuthor | null {
  const n = name.trim().toLowerCase();
  if (!n) return null;
  if (n === "nathan" || n.startsWith("nathan ")) return "Nathan";
  if (n === "annie" || n.startsWith("annie ")) return "Annie";
  return name.trim();
}

export function useAuthor() {
  const [override, setOverrideState] = useState<AuthorOverride>("auto");
  const [viewerName, setViewerName] = useState<string | null>(null);
  const [signedIn, setSignedIn] = useState(false);

  useEffect(() => {
    const saved = localStorage.getItem(KEY);
    if (saved === "Nathan" || saved === "Annie" || saved === "auto") {
      setOverrideState(saved);
    }
  }, []);

  useEffect(() => {
    let cancelled = false;
    void (async () => {
      try {
        const res = await fetch("/api/me", { cache: "no-store" });
        if (!res.ok) return;
        const data = (await res.json()) as {
          verified?: boolean;
          name?: string;
        };
        if (cancelled) return;
        if (data.verified && data.name) {
          setSignedIn(true);
          setViewerName(data.name);
        } else {
          setSignedIn(false);
          setViewerName(null);
        }
      } catch {
        if (!cancelled) {
          setSignedIn(false);
          setViewerName(null);
        }
      }
    })();
    return () => {
      cancelled = true;
    };
  }, []);

  const setOverride = (value: AuthorOverride) => {
    setOverrideState(value);
    localStorage.setItem(KEY, value);
  };

  const author: CommentAuthor = useMemo(() => {
    if (override === "Nathan" || override === "Annie") return override;
    if (viewerName) return mapKnownName(viewerName) ?? viewerName;
    return "Nathan";
  }, [override, viewerName]);

  return {
    author,
    override,
    setOverride,
    viewerName,
    signedIn,
  };
}
