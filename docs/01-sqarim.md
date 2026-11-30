# 1. Sqarim: AI në cloud dhe Microsoft Foundry

> **Qëllimi i kapitullit:** të kuptoni *çfarë* po ndërtojmë dhe *pse*, para se të shkruajmë kod.
> Koha e leximit: rreth 20 minuta.

## 1.1 Çfarë po ndërtojmë

Ndërtojmë **Asistentin e Fakultetit**, një faqe web ku shkruani një pyetje dhe merrni përgjigje shqip nga një model AI.
Shembull: "Çfarë është një Resource Group?"

```
 Ju (shfletuesi)  ──pyetja──▶  Web App (.NET)  ──pyetja + token──▶  Modeli në Foundry
                  ◀─përgjigja─                 ◀────përgjigja──────
```

Faqja nuk "di" asgjë vetë. Ajo vetëm e përcjell pyetjen te një model që ekzekutohet në Azure dhe ua kthen përgjigjen.
I gjithë inteligjenca është te modeli. Puna jonë si inxhinierë cloud është ta **lidhim** atë në mënyrë të sigurt,
të lirë dhe të përsëritshme.

## 1.2 Çfarë është një model gjuhësor (LLM)?

Një **LLM** (Large Language Model) është një program i stërvitur mbi sasi të mëdha teksti. Në thelb bën një gjë:
**parashikon pjesën pasuese të tekstit**. Nga kjo aftësi e thjeshtë dalin shumë të tjera: përgjigjet, përmbledhjet,
përkthimet dhe shkrimi i kodit.

Tri gjëra që duhet t'i dini që në fillim:

| Fakti | Pasoja praktike |
|---|---|
| Modeli **nuk mban mend** biseda të mëparshme | çdo kërkesë duhet të dërgojë gjithë kontekstin (prompt-in e sistemit + pyetjen) |
| Modeli mund të **gabojë me siguri** ("hallucination") | për fakte të rëndësishme, verifikoni; në prodhim lidheni me dokumente (RAG) |
| Modeli **nuk ka akses** në të dhënat tuaja | di vetëm atë që i dërgoni në kërkesë |

Ne **nuk e stërvitim** modelin. E përdorim si **shërbim**, njësoj si një bazë të dhënash: dërgojmë kërkesë, marrim përgjigje.

## 1.3 Si duket një "bisedë" me modelin

Aplikacioni i dërgon modelit një listë mesazhesh. Çdo mesazh ka një **rol**:

```json
{
  "messages": [
    { "role": "system", "content": "Ti je Asistenti i Fakultetit. Përgjigju shqip, shkurt." },
    { "role": "user",   "content": "Çfarë është Managed Identity?" }
  ],
  "max_completion_tokens": 1500
}
```

- **system**: udhëzimi i padukshëm që përcakton sjelljen. Përdoruesi nuk e sheh, por modeli e ndjek.
- **user**: pyetja e përdoruesit.
- **assistant**: përgjigjet e mëparshme të modelit, nëse doni të vazhdoni një bisedë.

Përgjigjja kthehet kështu (e shkurtuar):

```json
{
  "model": "gpt-5.4-nano-2026-03-17",
  "choices": [ { "message": { "content": "Managed Identity është..." }, "finish_reason": "stop" } ],
  "usage": { "prompt_tokens": 72, "completion_tokens": 51, "total_tokens": 123 }
}
```

`usage` ju tregon saktësisht sa tokena u përdorën, dhe kjo është kostoja. Aplikacioni ynë e shfaq poshtë çdo përgjigjeje.

## 1.4 Çfarë është Microsoft Foundry?

**Microsoft Foundry** (më parë "Azure AI Foundry" / "Azure AI Studio") është platforma e Azure për të ndërtuar aplikacione AI.
Ajo ofron:

- një **katalog modelesh**: OpenAI GPT dhe modele nga ofrues të tjerë,
- **vendosjen (deployment)** e një modeli me adresë dhe kapacitet të vetin,
- një **portal** (https://ai.azure.com) për ta provuar modelin pa kod ("Playground"),
- **projekte** për të organizuar punën, dhe më vonë agjentë, kërkim në dokumente (RAG), vlerësim dhe monitorim,
- **filtra përmbajtjeje** (Content Safety) që bllokojnë automatikisht kërkesat dhe përgjigjet e dëmshme.

Në këtë mësim përdorim vetëm pjesën bazë: Foundry + Project + një model + aplikacioni.

### Pse Foundry dhe jo thjesht API-ja publike e OpenAI?

| | API e jashtme | Foundry në Azure |
|---|---|---|
| Hyrja | çelës API (sekret që mund të rrjedhë) | identitet Azure + rol, pa çelës |
| Ku shkojnë të dhënat | te një ofrues tjetër | brenda subscription-it tuaj, në rajonin që zgjidhni |
| Kontrolli | faturë dhe llogari e veçantë | i njëjti Azure: kosto, role, etiketa, politika |
| Infrastrukturë si kod | e kufizuar | Terraform, si çdo burim tjetër |
| Përdorimi në kompani | shpesh i ndaluar nga politikat | standardi në shumë organizata |

## 1.5 Fjalët kyçe

| Fjala | Shpjegimi | Te ne |
|---|---|---|
| **Model** | "truri", i trajnuar nga ofruesi | `gpt-5.4-nano` |
| **Version** | modelet përditësohen; versioni e fikson sjelljen | `2026-03-17` |
| **Deployment** | një kopje e emëruar e modelit, me kapacitet; aplikacioni thërret *emrin e deployment-it* | `asistenti` |
| **Token** | copa teksti (rreth ¾ e një fjale anglisht; shqipja zakonisht ka më shumë tokena për fjalë) | 72 + 51 në shembullin sipër |
| **TPM** | tokena në minutë, kapaciteti i deployment-it | 10 = 10 000 TPM |
| **Kuota** | sa TPM ju lejon Azure gjithsej për një model në një rajon | e ndarë mes studentëve |
| **Endpoint** | adresa e shërbimit | `https://ai-<emri>-xxxxx.cognitiveservices.azure.com` |
| **Prompt i sistemit** | udhëzimi fillestar i fshehur | "Përgjigju shqip, shkurt..." |
| **Reasoning** | modelet GPT-5 "mendojnë" para se të përgjigjen; kjo kushton tokena | `reasoning_effort = "minimal"` |

## 1.6 Kostoja: si funksionon

Foundry paguhet **sipas përdorimit** (pay-as-you-go). Pa pyetje, nuk ka kosto.

| Burimi | Kosto |
|---|---|
| Foundry resource, Project | falas (nuk ka kosto fikse) |
| Model deployment (GlobalStandard) | vetëm sipas tokenave hyrje + dalje |
| Web App F1 | falas |
| Role, Managed Identity | falas |

Një pyetje tipike në këtë mësim përdor 100-500 tokena, që me `gpt-5.4-nano` kushton një pjesë të vogël të një centi.
Megjithatë, pas ushtrimit bëni **gjithmonë** `terraform destroy`: zakoni i mirë është më i rëndësishëm se shuma.

> Çmimet ndryshojnë. Mos u mbështetni te numrat në dokumente. Shikoni **Cost Management** në portal
> ose https://azure.microsoft.com/pricing/details/cognitive-services/openai-service/.

## 1.7 Pse Terraform edhe për AI?

E njëjta logjikë si në mësimin e kaluar: përsëritshmëri, rishikim në Git, fshirje e pastër. Te AI ka edhe arsye shtesë:

- **Shumë cilësime të vogla** (versioni i modelit, kapaciteti, rolet, çaktivizimi i çelësave) që në portal harrohen lehtë.
  Në kod janë të shkruara, të rishikueshme dhe të testueshme.
- **Modelet ndryshojnë shpesh.** Ndërrimi i modelit bëhet me një rresht (`modeli_emri`) dhe `terraform apply`.
- **Siguria si rregull.** Testet tona kontrollojnë automatikisht që çelësat janë të çaktivizuar dhe që aplikacioni nuk ka sekrete.

Te [03-terraform.md](03-terraform.md#38-cli-kundrejt-terraform) e krahasojmë direkt me Azure CLI.

## 1.8 Kontrolloni veten

1. Pse aplikacioni duhet të dërgojë prompt-in e sistemit në *çdo* kërkesë?
2. Cili është ndryshimi mes *modelit* dhe *deployment-it*?
3. Nëse askush nuk e përdor aplikacionin për një javë, sa kushton modeli?
4. Ku e shihni sa tokena përdori një përgjigje?

Vazhdoni te [02-arkitektura.md](02-arkitektura.md).
