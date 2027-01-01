create table if not exists storyboard_docs (
  id text primary key,
  data jsonb not null,
  updated_at timestamptz not null default now()
);

create table if not exists storyboard_history (
  id bigserial primary key,
  doc_id text not null references storyboard_docs(id) on delete cascade,
  label text not null default '',
  snapshot jsonb not null,
  created_at timestamptz not null default now()
);

create index if not exists storyboard_history_doc_created
  on storyboard_history (doc_id, created_at desc);
