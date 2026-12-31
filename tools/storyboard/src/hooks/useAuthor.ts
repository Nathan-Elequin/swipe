"use client";

import { useEffect, useState } from "react";

const KEY = "spin-storyboard-author";

export function useAuthor() {
  const [author, setAuthorState] = useState<"Nathan" | "Annie">("Nathan");

  useEffect(() => {
    const saved = localStorage.getItem(KEY);
    if (saved === "Nathan" || saved === "Annie") setAuthorState(saved);
  }, []);

  const setAuthor = (a: "Nathan" | "Annie") => {
    setAuthorState(a);
    localStorage.setItem(KEY, a);
  };

  return { author, setAuthor };
}
