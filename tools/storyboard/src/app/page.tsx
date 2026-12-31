"use client";

import { useMemo, useState } from "react";
import { Flowchart } from "@/components/Flowchart";
import { SceneEditor } from "@/components/SceneEditor";
import { TutorialBoard } from "@/components/TutorialBoard";
import { useAuthor } from "@/hooks/useAuthor";
import { useBoard } from "@/hooks/useBoard";
import type { SceneStatus } from "@/lib/types";
import { STATUS_COLOR } from "@/lib/speakers";

export default function HomePage() {
  const { doc, setDoc, undo, saving, error, readOnly, reload } = useBoard();
  const { author, setAuthor } = useAuthor();
  const [sceneId, setSceneId] = useState<string | null>(null);
  const [query, setQuery] = useState("");
  const [filterStatus, setFilterStatus] = useState<SceneStatus | "All">("All");
  const [filterSpeaker, setFilterSpeaker] = useState("All");
  const [drawerOpen, setDrawerOpen] = useState(false);

  const scene = useMemo(
    () => doc?.scenes.find((s) => s.id === sceneId) ?? null,
    [doc, sceneId],
  );

  const statusBanner =
    error || readOnly ? (
      <div className={`notes-box ${readOnly ? "warn-box" : ""}`}>
        <p style={{ margin: 0 }}>{error ?? "Read-only seed copy."}</p>
        <button
          type="button"
          className="primary"
          style={{ marginTop: 8 }}
          onClick={() => void reload()}
        >
          Retry shared board
        </button>
      </div>
    ) : null;

  if (!doc) {
    return (
      <main className="app-shell">
        <h1>Spinheritance Storyboard</h1>
        <p className="muted">Loading cutscenes…</p>
      </main>
    );
  }

  if (sceneId === "tutorial" && doc.tutorial) {
    return (
      <main className="app-shell">
        {statusBanner}
        <div className="toolbar" style={{ marginBottom: 8 }}>
          <label>
            Author{" "}
            <select
              value={author}
              onChange={(e) =>
                setAuthor(e.target.value as "Nathan" | "Annie")
              }
            >
              <option>Nathan</option>
              <option>Annie</option>
            </select>
          </label>
          <span className={saving ? "save-dot busy" : "save-dot"}>
            {saving
              ? "Saving…"
              : readOnly
                ? "Read-only (offline)"
                : "Saved to shared board"}
          </span>
          <button
            type="button"
            className="ghost"
            onClick={() => void undo()}
            disabled={readOnly}
          >
            Undo last save
          </button>
        </div>
        <TutorialBoard
          tutorial={doc.tutorial}
          author={author}
          onBack={() => setSceneId(null)}
          onChange={(tutorial) => setDoc({ ...doc, tutorial })}
        />
      </main>
    );
  }

  if (scene) {
    return (
      <main className="app-shell">
        {statusBanner}
        <div className="toolbar" style={{ marginBottom: 8 }}>
          <label>
            Author{" "}
            <select
              value={author}
              onChange={(e) =>
                setAuthor(e.target.value as "Nathan" | "Annie")
              }
            >
              <option>Nathan</option>
              <option>Annie</option>
            </select>
          </label>
          <span className={saving ? "save-dot busy" : "save-dot"}>
            {saving
              ? "Saving…"
              : readOnly
                ? "Read-only (offline)"
                : "Saved to shared board"}
          </span>
          <button
            type="button"
            className="ghost"
            onClick={() => void undo()}
            disabled={readOnly}
          >
            Undo last save
          </button>
        </div>
        <SceneEditor
          scene={scene}
          author={author}
          onBack={() => setSceneId(null)}
          onChange={(next) => {
            setDoc({
              ...doc,
              scenes: doc.scenes.map((s) => (s.id === next.id ? next : s)),
            });
          }}
        />
      </main>
    );
  }

  return (
    <main className="app-shell">
      {statusBanner}
      <header className="app-header">
        <div>
          <h1>Spinheritance Storyboard</h1>
          <p className="muted">
            Cutscenes + tutorial beats · phone-first · shared saves
          </p>
        </div>
        <div className="toolbar">
          <label>
            Author{" "}
            <select
              value={author}
              onChange={(e) =>
                setAuthor(e.target.value as "Nathan" | "Annie")
              }
            >
              <option>Nathan</option>
              <option>Annie</option>
            </select>
          </label>
          <span className={saving ? "save-dot busy" : "save-dot"}>
            {saving ? "Saving…" : readOnly ? "Read-only (offline)" : "Synced"}
          </span>
          <a className="ghost" href="/api/export">
            Export all
          </a>
          <button
            type="button"
            className="ghost"
            onClick={() => {
              const input = document.createElement("input");
              input.type = "file";
              input.accept = "application/json";
              input.onchange = async () => {
                const file = input.files?.[0];
                if (!file) return;
                const parsed = JSON.parse(await file.text());
                const res = await fetch("/api/import", {
                  method: "POST",
                  headers: { "content-type": "application/json" },
                  body: JSON.stringify(
                    parsed.scenes
                      ? { doc: parsed }
                      : parsed.trackId && (parsed.beats || parsed.lines)
                        ? {
                            trackId: parsed.trackId,
                            beats: parsed.beats || parsed.lines,
                          }
                        : { scene: parsed.scene ?? parsed },
                  ),
                });
                if (res.ok) location.reload();
              };
              input.click();
            }}
          >
            Import
          </button>
          <button
            type="button"
            className="primary"
            onClick={() => setDrawerOpen((v) => !v)}
          >
            {drawerOpen ? "Hide list" : "Scene list"}
          </button>
        </div>
      </header>

      <div className="filters">
        <input
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          placeholder="Search scene or line text"
        />
        <select
          value={filterStatus}
          onChange={(e) =>
            setFilterStatus(e.target.value as SceneStatus | "All")
          }
        >
          <option value="All">All statuses</option>
          <option>Existing</option>
          <option>Draft</option>
          <option>Planned</option>
          <option>Legacy</option>
        </select>
        <select
          value={filterSpeaker}
          onChange={(e) => setFilterSpeaker(e.target.value)}
        >
          <option value="All">All speakers</option>
          <option value="nib">Nib</option>
          <option value="grandpa">Grandpa</option>
          <option value="narration">Narration</option>
          <option value="caption">Caption</option>
        </select>
      </div>

      {drawerOpen && (
        <details className="drawer" open>
          <summary>Scenes ({doc.scenes.length})</summary>
          <ul className="scene-list">
            {doc.scenes.map((s) => (
              <li key={s.id}>
                <button type="button" onClick={() => setSceneId(s.id)}>
                  <span
                    className="status-pill"
                    style={{ background: STATUS_COLOR[s.status] }}
                  >
                    {s.status}
                  </span>
                  <strong>{s.title}</strong>
                  <span className="muted">{s.group}</span>
                </button>
              </li>
            ))}
          </ul>
        </details>
      )}

      <Flowchart
        scenes={doc.scenes}
        filterStatus={filterStatus}
        filterSpeaker={filterSpeaker}
        query={query}
        onOpen={setSceneId}
        tutorialTrackTitles={
          doc.tutorial
            ? [
                "shortened_guided",
                "original_long",
                "popin",
                "proposed_short",
                "proposed_short_nib_first",
              ]
                .map((id) => doc.tutorial?.meta?.[id as keyof typeof doc.tutorial.meta]?.title)
                .filter((t): t is string => !!t)
            : undefined
        }
      />
    </main>
  );
}
