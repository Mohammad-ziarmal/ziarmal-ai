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
- ځواب لنډ او کره وي: تر ۱۵ کرښو زیات نه، مګر محاسبه چي ګامونه غواړي.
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
          max_tokens: 500,
          temperature: 0.3,
          messages: [
            { role: "system", content: SYSTEM_PROMPT },
            { role: "user", content: question },
          ],
        }),
      },
    );

    if (!resp.ok) {
      return json({ error: "ai_unavailable" }, 502);
    }
    const data = await resp.json();
    const answer = data?.choices?.[0]?.message?.content?.trim();
    if (!answer) {
      return json({ error: "empty_answer" }, 502);
    }
    return json({ answer });
  } catch (_) {
    return json({ error: "ai_unavailable" }, 502);
  }
});
