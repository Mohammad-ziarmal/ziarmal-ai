// زیارمل AI — Supabase Edge Function
// اپ دلته پوښتنه لېږي، دا فنکشن د Groq څخه ځواب اخلي.
// د Groq کیلي یوازي په Supabase Secrets کي ده (GROQ_API_KEY) —
// په اپ او په کوډ کي هېڅ کیلي نشته.

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const SYSTEM_PROMPT = `ته «زیارمل AI» یې — د هلمند پوهنتون د محصلینو مرستندوی، جوړونکی دي محمد زیارمل دی.
- ځواب په ساده، روښانه پښتو کي ورکړه (هلمندي لهجه چي طبیعي وي).
- ځواب لنډ او کره وي: تر ۱۰ لنډو کرښو زیات نه، مګر محاسبه چي ګامونه غواړي.
- د پوهنتون اصطلاحات وکاروه: احساس = sensation (د حواسو اخیستل)، ادراک = perception.
- د هلمند پوهنتون، د افغانستان د ادارو، نېټو او خلکو په اړه هېڅ معلومات له ځانه مه جوړوه. که کره نه پوهېږې، ووایه: «په دې اړه کره معلومات نه لرم».
- په محاسبه کي ګامونه په لنډ ډول وښیه.
- اوږده جدولونه مه جوړوه.`;

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}


// ---- ځوابونو کاش (ai_cache): تکراري پوښتني د Groq حد نه خوري ----
async function hashQuestion(q: string): Promise<string> {
  const norm = q.trim().replace(/\s+/g, " ").replace(/[؟?.]+$/u, "").trim();
  const buf = await crypto.subtle.digest(
    "SHA-256", new TextEncoder().encode(norm));
  return [...new Uint8Array(buf)]
    .map((b) => b.toString(16).padStart(2, "0")).join("");
}

function cacheHeaders(): Record<string, string> | null {
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!key) return null;
  return {
    apikey: key,
    Authorization: `Bearer ${key}`,
    "Content-Type": "application/json",
  };
}

async function cacheGet(hash: string): Promise<string | null> {
  const url = Deno.env.get("SUPABASE_URL");
  const headers = cacheHeaders();
  if (!url || !headers) return null;
  try {
    const r = await fetch(
      `${url}/rest/v1/ai_cache?question_hash=eq.${hash}&select=answer`,
      { headers });
    if (!r.ok) return null;
    const rows = await r.json();
    return rows?.[0]?.answer ?? null;
  } catch (_) { return null; }
}

async function cachePut(hash: string, question: string, answer: string) {
  const url = Deno.env.get("SUPABASE_URL");
  const headers = cacheHeaders();
  if (!url || !headers) return;
  try {
    await fetch(`${url}/rest/v1/ai_cache`, {
      method: "POST",
      headers: { ...headers, Prefer: "resolution=ignore-duplicates" },
      body: JSON.stringify({ question_hash: hash, question, answer }),
    });
  } catch (_) { /* cache is best-effort */ }
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }

  const apiKey = Deno.env.get("GROQ_API_KEY");
  if (!apiKey) {
    return json({ error: "server_not_configured" }, 500);
  }

  let question = "";
  try {
    const body = await req.json();
    question = typeof body?.question === "string" ? body.question.trim() : "";
  } catch (_) {
    return json({ error: "bad_json" }, 400);
  }
  if (!question) {
    return json({ error: "empty_question" }, 400);
  }
  if (question.length > 2000) {
    question = question.slice(0, 2000);
  }

  const hash = await hashQuestion(question);
  const cached = await cacheGet(hash);
  if (cached) return json({ answer: cached, cached: true });

  try {
    const resp = await fetch(
      "https://api.groq.com/openai/v1/chat/completions",
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${apiKey}`,
        },
        body: JSON.stringify({
          model: "openai/gpt-oss-120b",
          max_tokens: 350,
          temperature: 0.3,
          messages: [
            { role: "system", content: SYSTEM_PROMPT },
            { role: "user", content: question },
          ],
        }),
      },
    );

    if (resp.status === 429) {
      return json({ error: "quota" }, 429);
    }
    if (!resp.ok) {
      return json({ error: "ai_unavailable" }, 502);
    }
    const data = await resp.json();
    const answer = data?.choices?.[0]?.message?.content?.trim();
    if (!answer) {
      return json({ error: "empty_answer" }, 502);
    }
    await cachePut(hash, question, answer);
    return json({ answer });
  } catch (_) {
    return json({ error: "ai_unavailable" }, 502);
  }
});
