"use client";

import { useState } from "react";
import { uid } from "@/lib/ids";
import type { PanelComment } from "@/lib/types";

export function CommentsThread({
  comments,
  author,
  onChange,
  activePinId,
  onHighlightPin,
  title = "Comments",
}: {
  comments: PanelComment[];
  author: "Nathan" | "Annie" | "Spin";
  onChange: (next: PanelComment[]) => void;
  activePinId?: string | null;
  onHighlightPin?: (pinId: string | null) => void;
  title?: string;
}) {
  const [text, setText] = useState("");
  const [replyTo, setReplyTo] = useState<string | null>(null);

  const openCount = comments.filter((c) => !c.resolved).length;

  const add = () => {
    if (!text.trim()) return;
    const next: PanelComment = {
      id: uid("cmt"),
      author,
      body: text.trim(),
      createdAt: new Date().toISOString(),
      replies: [],
    };
    if (replyTo) {
      onChange(
        comments.map((c) =>
          c.id === replyTo
            ? { ...c, replies: [...(c.replies ?? []), next] }
            : c,
        ),
      );
      setReplyTo(null);
    } else {
      onChange([...comments, next]);
    }
    setText("");
  };

  const toggleResolved = (id: string) => {
    onChange(
      comments.map((c) =>
        c.id === id ? { ...c, resolved: !c.resolved } : c,
      ),
    );
  };

  return (
    <section className="comments">
      <header>
        <h3>
          {title}{" "}
          {openCount > 0 && <span className="badge">{openCount}</span>}
        </h3>
      </header>
      <ul>
        {comments.map((c) => (
          <li
            key={c.id}
            className={[
              c.resolved ? "resolved" : "",
              c.pinId && activePinId === c.pinId ? "pin-active" : "",
            ]
              .filter(Boolean)
              .join(" ")}
          >
            <div className="cmt-head">
              <strong>{c.author}</strong>
              <time>{new Date(c.createdAt).toLocaleString()}</time>
              {c.pinId && (
                <button
                  type="button"
                  className="linkish"
                  onClick={() => onHighlightPin?.(c.pinId!)}
                >
                  pin
                </button>
              )}
              <button
                type="button"
                className="linkish"
                onClick={() => toggleResolved(c.id)}
              >
                {c.resolved ? "Unresolve" : "Resolve"}
              </button>
              <button
                type="button"
                className="linkish"
                onClick={() => setReplyTo(c.id)}
              >
                Reply
              </button>
            </div>
            <p>{c.body}</p>
            {(c.replies ?? []).map((r) => (
              <div key={r.id} className="reply">
                <strong>{r.author}</strong>
                <span>{r.body}</span>
              </div>
            ))}
          </li>
        ))}
      </ul>
      <div className="cmt-compose">
        {replyTo && (
          <div className="replying">
            Replying…{" "}
            <button type="button" className="linkish" onClick={() => setReplyTo(null)}>
              cancel
            </button>
          </div>
        )}
        <textarea
          rows={2}
          value={text}
          onChange={(e) => setText(e.target.value)}
          placeholder="Leave a note…"
        />
        <button type="button" className="primary" onClick={add}>
          Comment
        </button>
      </div>
    </section>
  );
}
