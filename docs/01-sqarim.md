# 1. Sqarim: AI në cloud dhe Microsoft Foundry

## 1.1 Çfarë po ndërtojmë

Një faqe web ku shkruani një pyetje ("Çfarë është një Resource Group?") dhe merrni përgjigje shqip nga një model AI.
Faqja nuk "di" asgjë vetë: ajo e dërgon pyetjen te një model që ekzekutohet në Azure.

## 1.2 Çfarë është një model gjuhësor (LLM)?

Një **model gjuhësor** është një program i stërvitur mbi shumë tekst, që e parashikon fjalën pasuese. Nga kjo del aftësia
të përgjigjet, përmbledhë, përkthejë dhe shkruajë kod. Ne nuk e stërvitim; ne **e përdorim** si shërbim, si një bazë të dhënash:
dërgojmë kërkesë, marrim përgjigje.

## 1.3 Çfarë është Microsoft Foundry?

**Foundry** është platforma e Azure për të ndërtuar aplikacione AI. Ajo ofron:

- një **katalog modelesh** (OpenAI GPT, e të tjerë),
- vendosjen (deployment) e një modeli me një adresë të sigurt,
- një **portal** (https://ai.azure.com) për ta provuar modelin pa kod,
- **projekte** për të organizuar punën, dhe më vonë agjentë, kërkim në dokumente (RAG), vlerësim, etj.

Në mësim përdorim vetëm pjesën bazë: Foundry + Project + një model + aplikacioni.

## 1.3.1 Pse Foundry dhe jo thjesht API-ja e OpenAI?

| | API e jashtme | Foundry në Azure |
|---|---|---|
| Hyrja | çelës API (sekret që mund të rrjedhë) | identitet Azure + rol (pa çelës) |
| Ku rrjedhin të dhënat | te një ofrues tjetër | brenda tenant-it/subscription-it tuaj |
| Kontrolli | faturë e veçantë | i njëjti Azure: kosto, role, etiketa, politika |
| Infrastrukturë si kod | e kufizuar | Terraform si çdo burim tjetër |

## 1.4 Fjalët kyçe

- **Model** — "truri" (p.sh. `gpt-5.4-nano`).
- **Deployment** — një kopje e emëruar e modelit që aplikacioni thërret (te ne `asistenti`).
- **Token** — njësia e tekstit (afërsisht ¾ e një fjale). Paguhet sipas tokenave hyrje + dalje.
- **TPM** — tokena në minutë: kapaciteti/kuota e deployment-it. Ne vendosim 10 (10 mijë TPM) për të kufizuar koston.
- **Prompt i sistemit** — udhëzimi fillestar ("përgjigju shqip, shkurt").
- **Endpoint** — adresa e shërbimit: `https://<emri>.cognitiveservices.azure.com`.

## 1.5 Kostoja

- Foundry resource, Project, Web App F1 dhe rolet: **falas**.
- Modeli: paguhet **vetëm kur e përdorni**, sipas tokenave. Për pyetje mësimore janë qindarka.
- Pa përdorim, nuk ka kosto. Gjithsesi pas ushtrimit bëni `terraform destroy`.

Shih edhe [06-kostot-siguria-fjalori.md](06-kostot-siguria-fjalori.md).

## 1.6 Pse Terraform për AI?

Të njëjtat arsye si në mësimin e kaluar: përsëritshmëri, rishikim në Git, fshirje e pastër. Plus, në AI ka shumë cilësime
(kapaciteti, versioni i modelit, rolet) që në portal harrohen; në kod janë të shkruara dhe të testueshme.

Vazhdoni te [02-arkitektura.md](02-arkitektura.md).
