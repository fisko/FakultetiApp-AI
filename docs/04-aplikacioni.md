# 4. Aplikacioni: si flet kodi me modelin

> **Qëllimi i kapitullit:** të kuptoni çdo hap të `app/Program.cs`, nga klikimi te "Pyet" deri te përgjigja,
> dhe ta ekzekutoni aplikacionin lokalisht në kompjuterin tuaj, pa çelës API.

## 4.1 Pamja e përgjithshme

`Program.cs` është një aplikacion ASP.NET Core *minimal API*, rreth 150 rreshta, pa librari AI. Thërret modelin me
`HttpClient` të thjeshtë, që ta shihni **saktësisht** se çfarë dërgohet dhe çfarë kthehet.

| Rruga | Metoda | Çfarë bën |
|---|---|---|
| `/` | GET | faqja HTML me formularin |
| `/health` | GET | `{"statusi":"mirë", ...}`. E thërret App Service (health check). |
| `/pyet` | POST | merr `{"pyetja":"..."}`, pyet modelin, kthen përgjigjen dhe tokenat |

Paketa e vetme shtesë është `Azure.Identity`, për `DefaultAzureCredential`.

## 4.2 Rrjedha e një pyetjeje

```mermaid
sequenceDiagram
    participant S as Shfletuesi
    participant A as Program.cs
    participant E as Entra ID
    participant F as Foundry (modeli)
    S->>A: POST /pyet {"pyetja":"..."}
    A->>A: 1. validimi (1-500 shkronja)
    A->>E: 2. GetTokenAsync(cognitiveservices)
    E-->>A: token (vlen ~1 orë, ruhet në memorie)
    A->>F: 3. POST .../chat/completions<br/>Authorization: Bearer token
    F->>F: kontrollon rolin + Content Safety
    F-->>A: choices[0].message.content + usage
    A->>A: 4-5. gabimet / leximi i JSON
    A-->>S: {pergjigja, modeli, perdorimi, kohaMs}
```

## 4.3 Konfigurimi

```csharp
var endpoint   = (app.Configuration["FOUNDRY_ENDPOINT"] ?? "").TrimEnd('/');
var deployment = app.Configuration["MODEL_DEPLOYMENT"] ?? "asistenti";
```

`app.Configuration` lexon nga `appsettings.json`, variablat e ambientit dhe argumentet e komandës. Në Azure, Terraform i
vendos këto si `app_settings` (te `webapp.tf`), dhe App Service i bën variabla ambienti. **Asnjëra nuk është sekret.**
Endpoint-i është publik dhe pa token nuk hap asgjë.

## 4.4 Autentikimi: `DefaultAzureCredential`

```csharp
var credential = new DefaultAzureCredential();
var scope = new TokenRequestContext(new[] { "https://cognitiveservices.azure.com/.default" });
token = await credential.GetTokenAsync(scope, anulo);
```

`DefaultAzureCredential` provon me radhë disa burime identiteti dhe përdor të parin që funksionon:

| Rradha | Burimi | Kur funksionon |
|---|---|---|
| 1 | Environment | variablat `AZURE_CLIENT_ID` / `AZURE_CLIENT_SECRET` (nuk i përdorim) |
| 2 | Workload Identity | Kubernetes |
| 3 | **Managed Identity** | **në Azure Web App** ← kjo përdoret pas deploy |
| 4 | Visual Studio | jeni loguar në VS |
| 5 | **Azure CLI** | **keni bërë `az login`** ← kjo përdoret lokalisht |
| 6 | Azure PowerShell, azd, ... | |

Kjo do të thotë: **i njëjti kod** funksionon në Azure dhe në laptop, pa asnjë `if`. Ndryshon vetëm se kush jeni.

`scope` tregon për cilin shërbim kërkohet token-i. Token-i ka brenda identitetin tuaj (`oid`); Foundry e krahason me
rolet (`Cognitive Services OpenAI User`). Biblioteka e ruan token-in dhe e rinovon vetë para se të skadojë.

> **Provoni:** ngjiteni një token te https://jwt.ms për të parë përmbajtjen:
> `az account get-access-token --resource https://cognitiveservices.azure.com --query accessToken -o tsv`.
> Shihni fushat `aud` (për kë), `oid` (kush), `exp` (kur skadon). Mos e ndani token-in me të tjerë.

## 4.5 Kërkesa te modeli

```json
POST {endpoint}/openai/deployments/asistenti/chat/completions?api-version=2024-10-21
Authorization: Bearer eyJ0eXAi...

{
  "messages": [
    { "role": "system", "content": "Ti je Asistenti i Fakultetit..." },
    { "role": "user",   "content": "Çfarë është një Resource Group?" }
  ],
  "max_completion_tokens": 800,
  "reasoning_effort": "minimal"
}
```

| Fusha | Shpjegimi |
|---|---|
| URL `deployments/asistenti` | emri i deployment-it (jo i modelit), nga `MODEL_DEPLOYMENT` |
| `api-version` | versioni i API-së; fikson formatin e kërkesës/përgjigjes |
| `system` | "rregullat" e asistentit: gjuha, toni, kufijtë. Përdoruesi nuk e sheh. |
| `user` | pyetja e studentit |
| `max_completion_tokens` | tavani i përgjigjes. Modelet GPT-5 numërojnë këtu edhe tokenat e "mendimit" (*reasoning*), prandaj vlera nuk duhet të jetë shumë e vogël. Azure e zbret këtë vlerë nga kuota TPM **para** përgjigjes: me 2K TPM, 800 lejon rreth 2 pyetje në minutë. |
| `reasoning_effort` | `minimal` / `low` / `medium` / `high`: sa mendon modeli. Më shumë = më i saktë, por më i ngadaltë dhe më i shtrenjtë. |

> Modelet GPT-5 **nuk pranojnë** `temperature` dhe `max_tokens` (të vjetrat). Nëse i dërgoni, merrni `400 unsupported_parameter`.

Pse vetëm dy mesazhe? Modeli **nuk mban mend** asgjë mes kërkesave. Për një bisedë me disa pyetje, aplikacioni duhet të
dërgojë çdo herë gjithë historikun (`user`, `assistant`, `user`, ...). Ky është ushtrimi 19 te [06-ushtrime.md](06-ushtrime.md).

## 4.6 Përgjigja

```json
{
  "model": "gpt-5.4-nano-2026-03-17",
  "choices": [
    { "message": { "role": "assistant", "content": "Një Resource Group është..." },
      "finish_reason": "stop" }
  ],
  "usage": { "prompt_tokens": 72, "completion_tokens": 51, "total_tokens": 123 }
}
```

| Fusha | Si e përdor aplikacioni |
|---|---|
| `choices[0].message.content` | teksti që shfaqet |
| `finish_reason` | `stop` = mbaroi normalisht; `length` = u ndërpre te `max_completion_tokens` (shtojmë shënim); `content_filter` = u bllokua |
| `usage` | tokenat = **kostoja**. Shfaqen poshtë përgjigjes. |
| `model` | versioni i saktë që u përgjigj |

Aplikacioni i kthen shfletuesit një JSON më të thjeshtë:

```json
{ "pergjigja": "...", "modeli": "gpt-5.4-nano-2026-03-17",
  "perdorimi": { "hyrje": 72, "dalje": 51, "gjithsej": 123 }, "kohaMs": 3408 }
```

## 4.7 Gabimet

Aplikacioni i përkthen gabimet teknike në mesazhe që studenti i kupton. Teksti i plotë shkon te log-et
(`az webapp log tail`).

| Kodi | Shkaku i zakonshëm | Mesazhi në faqe | Zgjidhja |
|---|---|---|---|
| 400 | pyetje bosh ose > 500 shkronja | "Pyetja duhet të ketë 1-500 shkronja." | |
| 400 `content_filter` | Content Safety bllokoi pyetjen | "u bllokua nga filtri" | riformuloni |
| 401 / 403 | roli mungon ose nuk është përhapur ende | "nuk ka leje te modeli" | prisni 1-2 min; kontrolloni `azurerm_role_assignment.app_openai` |
| 404 | `MODEL_DEPLOYMENT` i gabuar | "Deployment-i ... nuk u gjet" | krahasoni me `terraform output modeli_deployment` |
| 429 | u tejkalua kuota TPM | "Kuota u tejkalua" | prisni një minutë (kapaciteti është qëllimisht i vogël, maks. 5) |
| 500 token | MI joaktive / pa `az login` | "nuk mori token nga Entra ID" | `az login` lokalisht; `identity` te Terraform |
| 504 | modeli nuk u përgjigj për 60 s | "nuk u përgjigj brenda 60 sekondave" | provoni përsëri |

## 4.8 Praktikat e mira në kod

| Praktika | Ku | Pse |
|---|---|---|
| Një `HttpClient` i vetëm | `var http = new HttpClient {...}` | krijimi i një klienti për çdo kërkesë i shteron portat (*socket exhaustion*) |
| Timeout 60 s | `Timeout = TimeSpan.FromSeconds(60)` | default-i është 100 s; përdoruesi nuk duhet të presë pa fund |
| `CancellationToken` | `anulo` | nëse përdoruesi mbyll faqen, kërkesa anulohet dhe nuk paguani për të |
| Validimi i hyrjes | `Length > 500` | kufizon koston dhe abuzimin |
| Log-e të strukturuara | `log.LogInformation("{Gjithsej} tokena...")` | mund të kërkohen dhe numërohen në Application Insights |
| Pa sekrete | asnjë çelës në kod ose konfigurim | asgjë për të rrjedhur në GitHub |

## 4.9 Ekzekutimi lokal

Ju duhen: .NET 10 SDK, Azure CLI, dhe infrastruktura e hapit 2 ose 3 e krijuar (Terraform ju jep rolin
`Cognitive Services OpenAI User` edhe **juve**, te `une_openai`).

```powershell
az login --tenant e7dd866d-a284-43a6-90aa-9aad6684a2f0
cd hapi-3-webapp
$env:FOUNDRY_ENDPOINT = terraform output -raw foundry_endpoint
$env:MODEL_DEPLOYMENT = terraform output -raw modeli_deployment
cd ..\app
dotnet run
```

Hapni adresën që shfaq `dotnet run` (p.sh. `http://localhost:5000`). Këtu `DefaultAzureCredential` përdor **Azure CLI**
(rradha 5), dhe jeni ju që thërrisni modelin, jo Web App.

Provoni edhe nga terminali:

```powershell
Invoke-RestMethod http://localhost:5000/pyet -Method Post -ContentType 'application/json' `
  -Body '{"pyetja":"Çfarë është Managed Identity?"}'
```

## 4.10 Kontrolloni veten

1. Pse aplikacioni funksionon lokalisht pa ndryshuar asnjë rresht kodi?
2. Çfarë ndodh nëse `max_completion_tokens` vendoset 20?
3. Pse prompt-i i sistemit dërgohet në **çdo** kërkesë?
4. Një student merr 403 menjëherë pas `apply`, por pas 2 minutash funksionon. Pse?

Vazhdoni te [05-demo.md](05-demo.md).
