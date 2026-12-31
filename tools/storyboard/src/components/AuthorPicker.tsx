"use client";

import type { AuthorOverride } from "@/hooks/useAuthor";

export function AuthorPicker({
  override,
  setOverride,
  viewerName,
  signedIn,
  author,
}: {
  override: AuthorOverride;
  setOverride: (v: AuthorOverride) => void;
  viewerName: string | null;
  signedIn: boolean;
  author: string;
}) {
  return (
    <label>
      Author{" "}
      <select
        value={override}
        onChange={(e) => setOverride(e.target.value as AuthorOverride)}
        title={signedIn ? `Signed in as ${viewerName}` : "Not signed in"}
      >
        <option value="auto">
          {signedIn && viewerName
            ? `Signed in (${viewerName})`
            : "Auto (signed-in name)"}
        </option>
        <option value="Nathan">Nathan (override)</option>
        <option value="Annie">Annie (override)</option>
      </select>
      <span className="muted" style={{ marginLeft: 6, fontSize: "0.8rem" }}>
        posting as {author}
      </span>
    </label>
  );
}
