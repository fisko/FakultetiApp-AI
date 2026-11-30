// Asistenti i Fakultetit — aplikacion i vogël që e thërret një model në Microsoft Foundry
// pa çelës: autentikimi bëhet me Managed Identity (në Azure) ose me "az login" (lokalisht).
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using Azure.Core;
using Azure.Identity;

var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();

var endpoint = (app.Configuration["FOUNDRY_ENDPOINT"] ?? "").TrimEnd('/');
var deployment = app.Configuration["MODEL_DEPLOYMENT"] ?? "asistenti";

// DefaultAzureCredential: provon Managed Identity kur ekzekutohet në Azure, ose "az login" në kompjuterin tuaj
var credential = new DefaultAzureCredential();
var http = new HttpClient();

const string Sistemi =
    "Ti je Asistenti i Fakultetit të Informatikës. Përgjigju gjithmonë shqip, shkurt dhe qartë, " +
    "për studentë fillestarë. Nëse nuk e di diçka, thuaje hapur.";

app.MapGet("/", () => Results.Content(Faqja, "text/html; charset=utf-8"));

app.MapGet("/health", () => Results.Ok(new { endpoint, deployment }));

app.MapPost("/pyet", async (PyetjaKerkesa kerkesa) =>
{
    if (string.IsNullOrWhiteSpace(kerkesa.Pyetja) || kerkesa.Pyetja.Length > 500)
        return Results.BadRequest(new { gabim = "Pyetja duhet të ketë 1-500 shkronja." });
    if (endpoint == "")
        return Results.Problem("FOUNDRY_ENDPOINT nuk është vendosur.");

    // Tokeni i Entra ID për shërbimet Cognitive Services; asnjë API key
    var token = await credential.GetTokenAsync(
        new TokenRequestContext(new[] { "https://cognitiveservices.azure.com/.default" }), default);

    var trupi = JsonSerializer.Serialize(new
    {
        messages = new object[]
        {
            new { role = "system", content = Sistemi },
            new { role = "user", content = kerkesa.Pyetja }
        },
        max_completion_tokens = 1500, // kufizon koston; modelet GPT-5 përdorin edhe tokena "mendimi"
        reasoning_effort = "minimal"
    });

    var url = $"{endpoint}/openai/deployments/{deployment}/chat/completions?api-version=2024-10-21";
    using var req = new HttpRequestMessage(HttpMethod.Post, url)
    {
        Content = new StringContent(trupi, Encoding.UTF8, "application/json")
    };
    req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token.Token);

    using var res = await http.SendAsync(req);
    var tekst = await res.Content.ReadAsStringAsync();
    if (!res.IsSuccessStatusCode)
        return Results.Problem($"Foundry ktheu {(int)res.StatusCode}: {tekst}");

    using var doc = JsonDocument.Parse(tekst);
    var pergjigja = doc.RootElement.GetProperty("choices")[0].GetProperty("message").GetProperty("content").GetString();
    return Results.Ok(new { pergjigja });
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
 h1{color:#0f6cbd} textarea{width:100%;height:90px;padding:8px;font-size:16px}
 button{background:#0f6cbd;color:#fff;border:0;padding:10px 20px;font-size:16px;border-radius:6px;cursor:pointer}
 #p{white-space:pre-wrap;background:#f3f6fa;padding:14px;border-radius:6px;margin-top:16px;min-height:40px}
</style></head><body>
<h1>Asistenti i Fakultetit</h1>
<p>Pyet çfarëdo për programimin ose për studimet. Përgjigjet vijnë nga një model në Microsoft Foundry.</p>
<textarea id="q" placeholder="P.sh. Çfarë është një Resource Group në Azure?"></textarea><br><br>
<button onclick="pyet()">Pyet</button>
<div id="p"></div>
<script>
async function pyet(){
  const p=document.getElementById('p'); p.textContent='Po mendoj...';
  const r=await fetch('/pyet',{method:'POST',headers:{'Content-Type':'application/json'},
    body:JSON.stringify({pyetja:document.getElementById('q').value})});
  const j=await r.json().catch(()=>({}));
  p.textContent=r.ok?j.pergjigja:('Gabim: '+(j.detail||j.gabim||r.status));
}
</script></body></html>
""";
}
