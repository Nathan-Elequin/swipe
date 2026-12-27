// Full survey, F2, right-click and victory submissions. D1 is the primary record.
export async function ensureFeedback(env) {
  await env.TIER_DB.prepare(
    "CREATE TABLE IF NOT EXISTS feedback_submissions (id INTEGER PRIMARY KEY AUTOINCREMENT, received_at TEXT NOT NULL, kind TEXT NOT NULL, source TEXT, build TEXT, is_test INTEGER NOT NULL DEFAULT 0, payload TEXT NOT NULL, github_issue INTEGER, github_error TEXT, telemetry_id INTEGER)"
  ).run();
}

export async function saveFullFeedback(env, payload, telemetryId = null) {
  await ensureFeedback(env);
  const source = String(payload.source || "unknown").slice(0, 40);
  const isTest = payload.is_test === true || payload.is_test === 1 || source === "editor";
  const body = JSON.stringify(payload);
  if (new TextEncoder().encode(body).length > 500000) throw new Error("feedback too large");
  const r = await env.TIER_DB.prepare(
    "INSERT INTO feedback_submissions (received_at, kind, source, build, is_test, payload, telemetry_id) VALUES (?, ?, ?, ?, ?, ?, ?)"
  ).bind(
    new Date().toISOString(),
    String(payload.kind || payload.type || "note").slice(0, 40),
    source,
    String(payload.build || payload.build_id || "").slice(0, 120),
    isTest ? 1 : 0,
    body,
    telemetryId
  ).run();
  return r.meta.last_row_id;
}

export async function listFeedback(env, includeTest) {
  await ensureFeedback(env);
  const full = await env.TIER_DB.prepare(
    "SELECT id, received_at, kind, source, build, is_test, payload, github_issue FROM feedback_submissions" +
    (includeTest ? "" : " WHERE is_test = 0") + " ORDER BY id DESC LIMIT 200"
  ).all();
  const rows = (full.results || []).map(r => ({ ...r, payload: JSON.parse(r.payload), partial: false }));
  const old = await env.TIER_DB.prepare(
    "SELECT id, received_at, source, build, is_test, payload FROM telemetry_events WHERE name = 'feedback'" +
    (includeTest ? "" : " AND is_test = 0") + " ORDER BY id DESC LIMIT 400"
  ).all();
  for (const r of old.results || []) {
    let payload = {};
    try { payload = JSON.parse(r.payload || "{}"); } catch {}
    if (payload.feedback_id != null) continue;
    rows.push({ ...r, id: "earlier-" + r.id, kind: payload.kind || "note", payload, partial: true });
  }
  rows.sort((a, b) => String(b.received_at).localeCompare(String(a.received_at)));
  return { feedback: rows.slice(0, 200) };
}

const page = "<!doctype html>\n<html lang=\"en\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">\n<meta name=\"robots\" content=\"noindex\"><title>Spinheritance feedback</title>\n<style>\nbody{margin:0;background:#14110e;color:#f3e6c8;font:16px/1.45 Georgia,serif}\nmain{max-width:900px;margin:auto;padding:24px}h1{color:#e8c36a;font-weight:normal}\na{color:#e8c36a}article{background:#1f1a16;border:1px solid #3a322b;padding:16px;margin:16px 0}\n.meta{color:#b9a88a;font-size:14px}pre{white-space:pre-wrap;overflow-wrap:anywhere;font:inherit;margin:8px 0}\ninput,button{font:inherit;padding:7px 10px}input{background:#2c251e;color:#f3e6c8;border:1px solid #6b5a40;min-width:240px}\nbutton{cursor:pointer}dt{color:#e8c36a;margin-top:10px}dd{margin:0;white-space:pre-wrap;overflow-wrap:anywhere}\n</style></head><body><main>\n<h1>Spinheritance feedback</h1>\n<p><a href=\"/dashboard/telemetry.html\">Player stats</a> \u00b7 <a href=\"/dashboard/tier-lists.html\">Rankings</a> \u00b7 <a href=\"/dashboard/board.html\">Player board</a></p>\n<form id=\"f\"><input id=\"key\" type=\"password\" placeholder=\"Private feedback key\" autocomplete=\"current-password\" required>\n<label><input id=\"tests\" type=\"checkbox\" style=\"min-width:0\"> Include tests</label>\n<button>Load feedback</button> <button type=\"button\" id=\"download\" disabled>Download JSON</button></form>\n<p id=\"status\" class=\"meta\" role=\"status\">Locked. Enter your private feedback key to load live player feedback.</p><div id=\"list\"></div>\n<script>\nconst $=id=>document.getElementById(id);let data=[];let loadSeq=0;\nfunction add(parent,tag,text,cls){const e=document.createElement(tag);e.textContent=text;if(cls)e.className=cls;parent.appendChild(e);return e}\nconst labels={note:\"Note\",rating:\"Fun rating\",answers:\"Answers\",card_name:\"Card\",card_id:\"Card ID\",email:\"Email\",contact:\"Contact\",nickname:\"Nickname\",buy_price:\"Would buy at\",tell_friend:\"Tell a friend\",why_this_over_others:\"Why this over others\",else:\"Anything else\",milestone:\"Milestone\",victory_code:\"Victory code\"};\nasync function load(){\n const seq=++loadSeq;\n const includeTests=$(\"tests\").checked;\n data=[];$(\"list\").replaceChildren();$(\"download\").disabled=true;\n const banner=document.getElementById(\"test-banner\");if(banner)banner.remove();\n if(!$(\"key\").value.trim()){$(\"status\").textContent=\"Locked. Enter your private feedback key to load live player feedback.\";return;}\n $(\"status\").textContent=\"Loading live player feedback\u2026\";\n try{\n  const r=await fetch(\"/?view=feedback\"+(includeTests?\"&test=1\":\"\"),{headers:{\"Authorization\":\"Bearer \"+$(\"key\").value.trim()},cache:\"no-store\"});\n  if(seq!==loadSeq)return;\n  if(!r.ok)throw new Error(r.status===401||r.status===403?\"Locked. That private key is not correct.\":\"Could not load live player feedback (\"+r.status+\").\");\n  const result=await r.json();\n  if(seq!==loadSeq)return;\n  if(!result||!Array.isArray(result.feedback))throw new Error(\"Could not load live player feedback: unexpected response.\");\n  data=result.feedback.filter(row=>includeTests||!row.is_test);\n  if(includeTests){const b=document.createElement(\"div\");b.id=\"test-banner\";b.setAttribute(\"role\",\"alert\");b.textContent=\"INCLUDES TEST SUBMISSIONS \u2014 entries marked (test) are not real player feedback\";b.style.cssText=\"position:sticky;top:0;z-index:1000;padding:14px;background:#ffdf00;color:#111;font:bold 18px Arial,sans-serif;text-align:center\";$(\"list\").before(b);}\n  try{sessionStorage.setItem(\"sp_feedback_key\",$(\"key\").value.trim())}catch{}\n  $(\"list\").replaceChildren();\n  for(const row of data){\n   const p=row.payload,a=add($(\"list\"),\"article\",\"\");\n   const kind=row.kind===\"offramp\"?\"Survey\":row.kind===\"victory_claim\"?\"Victory claim\":row.kind===\"monster\"?\"Monster comment\":row.kind===\"item\"?\"Item comment\":\"Feedback\";\n   add(a,\"h2\",kind+(row.is_test?\" (test)\":\"\"));\n   add(a,\"div\",new Date(row.received_at).toLocaleString()+\" \u00b7 \"+(row.build||\"unknown build\"),\"meta\");\n   if(row.partial)add(a,\"div\",\"Earlier submission: only a partial copy was retained.\",\"meta\");\n   const dl=add(a,\"dl\",\"\");\n   for(const k of Object.keys(labels)){\n    const v=p[k];if(v==null||v===\"\")continue;\n    if(k===\"answers\"){for(const [q,ans] of Object.entries(v)){add(dl,\"dt\",q);add(dl,\"dd\",String(ans));}continue;}\n    add(dl,\"dt\",labels[k]);add(dl,\"dd\",String(v));\n   }\n   const det=add(a,\"details\",\"\");add(det,\"summary\",\"Full submission\");add(det,\"pre\",JSON.stringify(p,null,2));\n  }\n  $(\"status\").textContent=data.length?data.length+\" submission\"+(data.length===1?\"\":\"s\"):(includeTests?\"No feedback or test submissions yet.\":\"No real player feedback yet.\");\n  $(\"download\").disabled=data.length===0;\n }catch(e){if(seq!==loadSeq)return;data=[];$(\"list\").replaceChildren();$(\"download\").disabled=true;$(\"status\").textContent=e.message}\n}\n$(\"f\").addEventListener(\"submit\",e=>{e.preventDefault();load()});\n$(\"tests\").checked=false;\n$(\"tests\").addEventListener(\"change\",load);\n$(\"download\").addEventListener(\"click\",()=>{const u=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:\"application/json\"}));const a=document.createElement(\"a\");a.href=u;a.download=\"spinheritance-feedback.json\";a.click();setTimeout(()=>URL.revokeObjectURL(u),1000)});\nconst frag=new URLSearchParams(location.hash.slice(1));\nif(frag.get(\"key\")){$(\"key\").value=frag.get(\"key\");history.replaceState(null,\"\",location.pathname)}\nelse{try{$(\"key\").value=sessionStorage.getItem(\"sp_feedback_key\")||\"\"}catch{}}\nif($(\"key\").value)load();\n</script></main></body></html>";
export function feedbackPage() {
  return new Response(page, { headers: {
    "Content-Type": "text/html; charset=utf-8",
    "Cache-Control": "no-store",
    "Referrer-Policy": "no-referrer",
    "X-Content-Type-Options": "nosniff",
    "X-Frame-Options": "DENY"
  }});
}
