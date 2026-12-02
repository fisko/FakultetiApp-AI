// Asistenti i Fakultetit: aplikacion i vogël që e thërret një model në Microsoft Foundry
// PA ÇELËS. Autentikimi bëhet me Managed Identity (në Azure) ose me "az login" (lokalisht).
//
// Rrjedha e një pyetjeje (shih docs/04-aplikacioni.md):
//   1. shfletuesi -> POST /pyet {"pyetja": "..."}
//   2. aplikacioni -> Entra ID: "më jep token për cognitiveservices"  (DefaultAzureCredential)
//   3. aplikacioni -> Foundry: POST .../chat/completions  me "Authorization: Bearer <token>"
//   4. Foundry kontrollon rolin, modeli gjeneron përgjigjen, aplikacioni ia kthen shfletuesit
using System.Diagnostics;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using Azure.Core;
using Azure.Identity;

var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();
var log = app.Logger;

// Konfigurimi vjen nga app_settings të Web App (Terraform i vendos). Lokalisht: variabla ambienti.
var endpoint = (app.Configuration["FOUNDRY_ENDPOINT"] ?? "").TrimEnd('/');
var deployment = app.Configuration["MODEL_DEPLOYMENT"] ?? "asistenti";
const string ApiVersion = "2024-10-21";

// DefaultAzureCredential provon me radhë disa mënyra hyrjeje dhe përdor të parën që funksionon:
// variabla ambienti -> Managed Identity (në Azure) -> Visual Studio -> Azure CLI ("az login") -> ...
var credential = new DefaultAzureCredential();
var scope = new TokenRequestContext(new[] { "https://cognitiveservices.azure.com/.default" });

// Një HttpClient i vetëm për gjithë aplikacionin (krijimi i shumë klientëve i shteron lidhjet)
var http = new HttpClient { Timeout = TimeSpan.FromSeconds(60) };

// Prompt-i i sistemit: "rregullat" që modeli i ndjek para çdo pyetjeje
const string Sistemi =
    "Ti je Asistenti i Fakultetit të Informatikës. Përgjigju gjithmonë shqip, shkurt dhe qartë, " +
    "për studentë fillestarë. Nëse nuk e di diçka, thuaje hapur.";

app.MapGet("/", () => Results.Content(Faqja, "text/html; charset=utf-8"));

// Kontrolli i shëndetit: App Service e thërret këtë për të ditur nëse aplikacioni është gjallë
app.MapGet("/health", () => Results.Ok(new { statusi = "mirë", endpoint, deployment }));

app.MapPost("/pyet", async (PyetjaKerkesa kerkesa, CancellationToken anulo) =>
{
    // 1. Validimi i hyrjes: mos i dërgo modelit tekst bosh ose shumë të gjatë (kosto)
    if (string.IsNullOrWhiteSpace(kerkesa.Pyetja) || kerkesa.Pyetja.Length > 500)
        return Results.BadRequest(new { gabim = "Pyetja duhet të ketë 1-500 shkronja." });
    if (endpoint == "")
        return Results.Problem("FOUNDRY_ENDPOINT nuk është vendosur (shih app_settings).");

    var ora = Stopwatch.StartNew();

    // 2. Token-i nga Entra ID. Vlen rreth 1 orë; biblioteka e ruan dhe e rinovon vetë.
    AccessToken token;
    try
    {
        token = await credential.GetTokenAsync(scope, anulo);
    }
    catch (AuthenticationFailedException ex)
    {
        log.LogError(ex, "Nuk u mor token nga Entra ID");
        return Results.Problem(
            "Aplikacioni nuk mori token nga Entra ID. Në Azure: a është aktive Managed Identity? " +
            "Lokalisht: a keni bërë 'az login'?", statusCode: 500);
    }

    // 3. Kërkesa te modeli (Chat Completions API). messages = biseda: system + user
    var trupi = JsonSerializer.Serialize(new
    {
        messages = new object[]
        {
            new { role = "system", content = Sistemi },
            new { role = "user", content = kerkesa.Pyetja }
        },
        max_completion_tokens = 800, // tavani i përgjigjes (kosto). GPT-5 numëron edhe tokenat e "mendimit".
        // Azure e zbret këtë vlerë nga kuota TPM para përgjigjes: me 2K TPM, 1500 do të lejonte vetëm 1 pyetje/minutë.
        reasoning_effort = "minimal"   // sa "mendon" modeli para se të përgjigjet: minimal = më shpejt, më lirë
    });

    var url = $"{endpoint}/openai/deployments/{deployment}/chat/completions?api-version={ApiVersion}";
    using var req = new HttpRequestMessage(HttpMethod.Post, url)
    {
        Content = new StringContent(trupi, Encoding.UTF8, "application/json")
    };
    req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token.Token);

    HttpResponseMessage res;
    try
    {
        res = await http.SendAsync(req, anulo);
    }
    catch (TaskCanceledException)
    {
        return Results.Problem("Modeli nuk u përgjigj brenda 60 sekondave. Provoni përsëri.", statusCode: 504);
    }

    using (res)
    {
        var tekst = await res.Content.ReadAsStringAsync(anulo);

        // 4. Gabimet më të shpeshta, të përkthyera në mesazhe të kuptueshme
        if (!res.IsSuccessStatusCode)
        {
            log.LogWarning("Foundry ktheu {Kodi}: {Trupi}", (int)res.StatusCode, tekst);
            var mesazhi = (int)res.StatusCode switch
            {
                401 or 403 => "Aplikacioni nuk ka leje te modeli. Kontrolloni rolin 'Cognitive Services OpenAI User' (mund të duhen 1-2 minuta pas apply).",
                404 => $"Deployment-i '{deployment}' nuk u gjet. Kontrolloni MODEL_DEPLOYMENT.",
                429 => "Kuota (TPM) u tejkalua. Prisni pak sekonda dhe provoni përsëri.",
                400 when tekst.Contains("content_filter") => "Pyetja u bllokua nga filtri i përmbajtjes (Content Safety).",
                _ => $"Foundry ktheu {(int)res.StatusCode}."
            };
            return Results.Problem(mesazhi, statusCode: (int)res.StatusCode);
        }

        // 5. Leximi i përgjigjes: choices[0].message.content + usage (tokenat = kostoja)
        using var doc = JsonDocument.Parse(tekst);
        var rrenja = doc.RootElement;
        var zgjedhja = rrenja.GetProperty("choices")[0];
        var pergjigja = zgjedhja.GetProperty("message").GetProperty("content").GetString() ?? "";
        var arsyeja = zgjedhja.GetProperty("finish_reason").GetString();
        if (arsyeja == "length") pergjigja += "\n\n[Përgjigja u ndërpre: u arrit max_completion_tokens.]";
        if (arsyeja == "content_filter") pergjigja = "Përgjigja u bllokua nga filtri i përmbajtjes.";

        var usage = rrenja.GetProperty("usage");
        var perdorimi = new
        {
            hyrje = usage.GetProperty("prompt_tokens").GetInt32(),
            dalje = usage.GetProperty("completion_tokens").GetInt32(),
            gjithsej = usage.GetProperty("total_tokens").GetInt32()
        };

        log.LogInformation("Pyetje e përgjigjur: {Gjithsej} tokena në {Ms} ms", perdorimi.gjithsej, ora.ElapsedMilliseconds);
        return Results.Ok(new
        {
            pergjigja,
            modeli = rrenja.GetProperty("model").GetString(),
            perdorimi,
            kohaMs = ora.ElapsedMilliseconds
        });
    }
});

app.Run();

record PyetjaKerkesa(string Pyetja);

partial class Program
{
    const string Faqja = """
<!doctype html>
<html lang="sq"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Asistenti i Fakultetit</title>
<style>
 body{font-family:Segoe UI,Arial,sans-serif;max-width:760px;margin:40px auto;padding:0 16px;color:#222}
 h1{color:#0f6cbd;margin-bottom:4px} .nen{color:#555;margin-top:0}
 textarea{width:100%;height:90px;padding:8px;font-size:16px;box-sizing:border-box}
 button{background:#0f6cbd;color:#fff;border:0;padding:10px 20px;font-size:16px;border-radius:6px;cursor:pointer}
 button:disabled{background:#8aa9c8;cursor:wait}
 #p{white-space:pre-wrap;background:#f3f6fa;padding:14px;border-radius:6px;margin-top:16px;min-height:40px}
 #p.gabim{background:#fde7e9;color:#a4262c}
 #info{color:#666;font-size:13px;margin-top:6px}
 footer{margin-top:32px;color:#888;font-size:12px}
</style></head><body>
<h1>Asistenti i Fakultetit</h1>
<p class="nen">Pyet për programimin ose për studimet. Përgjigjet vijnë nga një model në Microsoft Foundry.</p>
<textarea id="q" maxlength="500" placeholder="P.sh. Çfarë është një Resource Group në Azure?"></textarea>
<div id="info">Ctrl+Enter për të dërguar · maksimumi 500 shkronja</div><br>
<button id="b" onclick="pyet()">Pyet</button>
<div id="p"></div>
<div id="info2" style="color:#666;font-size:13px;margin-top:6px"></div>
<footer>Pa çelës API: aplikacioni hyn me Managed Identity. Mos shkruani të dhëna personale.</footer>
<script>
const q=document.getElementById('q'), b=document.getElementById('b'), p=document.getElementById('p'), i2=document.getElementById('info2');
q.addEventListener('keydown',e=>{ if(e.ctrlKey && e.key==='Enter') pyet(); });
async function pyet(){
  if(!q.value.trim()) return;
  b.disabled=true; p.className=''; p.textContent='Po mendoj...'; i2.textContent='';
  try{
    const r=await fetch('/pyet',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({pyetja:q.value})});
    const j=await r.json().catch(()=>({}));
    if(r.ok){
      p.textContent=j.pergjigja;
      i2.textContent=`Modeli: ${j.modeli} · tokena: ${j.perdorimi.hyrje} hyrje + ${j.perdorimi.dalje} dalje = ${j.perdorimi.gjithsej} · ${j.kohaMs} ms`;
    } else { p.className='gabim'; p.textContent='Gabim: '+(j.detail||j.gabim||r.status); }
  } catch(e){ p.className='gabim'; p.textContent='Gabim rrjeti: '+e.message; }
  finally{ b.disabled=false; }
}
</script></body></html>
""";
}
