# 2. Arkitektura

> **Qëllimi i kapitullit:** të lexoni vizatimin dhe të kuptoni rolin e çdo kutie, si dhe rrjedhën e sigurisë
> (si hyn aplikacioni te modeli pa asnjë fjalëkalim).

![Arkitektura](img/arkitektura-foundry.svg)

## 2.1 Si lexohet vizatimi

Kutia e madhe me vijë të ndërprerë është **Resource Group** `rg-<emri>`: "folderi" juaj, i njëjti si në mësimet e kaluara.
Grupi ekziston; Terraform vetëm shton burimet AI brenda tij dhe `terraform destroy` fshin vetëm ato. Brenda ka tri pjesë: Web App, Foundry dhe Entra ID (identiteti).

### Web App (e majta)

| Pjesa | Çfarë është | Pse e kemi |
|---|---|---|
| **App Service Plan F1** | "kompjuteri" ku ekzekutohet aplikacioni | F1 është falas; mjafton për demo |
| **Web App** (Linux, .NET 10) | aplikacioni ynë: faqja `/`, `POST /pyet`, `/health` | ndërfaqja për përdoruesin |
| **Managed Identity** | një identitet që Azure ia jep vetë aplikacionit | që aplikacioni të hyjë te modeli **pa fjalëkalim** |
| **App settings** | variabla ambienti: `FOUNDRY_ENDPOINT`, `MODEL_DEPLOYMENT` | aplikacioni e di ku ta gjejë modelin; asnjë sekret |
| **Health check + logs** | Azure kontrollon `/health`; log-et lexohen me `az webapp log tail` | diagnostikim i shpejtë kur diçka nuk shkon |

### Foundry (e djathta)

Tri nivele, secili brenda tjetrit:

```
Foundry resource  (ai-<emri>-xxxxx)         ← endpoint, siguria, rolet
 ├── Project      (projekti-<emri>)         ← hapësira e punës: agjentë, të dhëna, vlerësime
 └── Deployment   (asistenti)               ← modeli gpt-5.4-nano me 2K TPM (GlobalStandard)
```

1. **Foundry resource** (`azurerm_cognitive_account`, `kind = "AIServices"`): shërbimi kryesor, me adresën e vet (endpoint).
   Çelësat janë të çaktivizuar (`local_auth_enabled = false`), kështu që hyhet vetëm me Entra ID.
2. **Project** (`azurerm_cognitive_account_project`): hapësira e punës në portalin https://ai.azure.com. Këtu do të ndërtoni
   më vonë agjentë dhe do të ngarkoni dokumente.
3. **Model deployment** (`azurerm_cognitive_deployment`): modeli i vendosur me emrin `asistenti`.

> **Pse deployment-i varet nga resource-i dhe jo nga projekti?** Në Foundry, modelet vendosen në nivel resource-i dhe
> **ndahen** nga të gjitha projektet brenda tij. Një resource me dy projekte (p.sh. "dev" dhe "test") përdor të njëjtat modele.

### Entra ID

**Microsoft Entra ID** (ish Azure AD) është shërbimi i identitetit. Ai lëshon **tokena**: "biletë" afatshkurtra (rreth 1 orë)
që vërtetojnë "kush jam unë". Foundry e pranon biletën vetëm nëse identiteti ka **rolin** e duhur.

## 2.2 Rrjedha e një pyetjeje

```mermaid
sequenceDiagram
    autonumber
    actor S as Studenti (shfletuesi)
    participant W as Web App (.NET)
    participant E as Entra ID
    participant F as Foundry (asistenti)
    S->>W: POST /pyet {"pyetja": "..."}
    W->>E: Managed Identity: "më jep token për cognitiveservices"
    E-->>W: token (vlen ~1 orë)
    W->>F: POST /openai/deployments/asistenti/chat/completions<br/>Authorization: Bearer token
    F->>F: A ka ky identitet rolin "Cognitive Services OpenAI User"?
    F-->>W: përgjigja + usage (tokenat)
    W-->>S: përgjigja, modeli, tokenat, koha
```

Hap pas hapi:

1. **Pyetja.** Studenti e shkruan në faqe dhe shfletuesi e dërgon te `/pyet`.
2. **Kërkesa për token.** Web App i kërkon Entra ID-së një token. Nuk dërgon fjalëkalim: Azure e di që kërkesa vjen nga
   kjo Web App, sepse identiteti është i lidhur me burimin.
3. **Token-i.** Entra ID kthen një token të nënshkruar. Biblioteka `Azure.Identity` e ruan dhe e rinovon vetë.
4. **Thirrja te modeli.** Web App e dërgon pyetjen me token-in në header-in `Authorization`.
5. **Kontrolli i rolit (RBAC).** Foundry kontrollon nëse identiteti ka rolin **Cognitive Services OpenAI User** mbi këtë resource.
   Pa rol, përgjigjja është **401/403**. Roli jepet nga Terraform (`azurerm_role_assignment.app_openai`).
6. **Përgjigja.** Modeli gjeneron tekstin. Filtri i përmbajtjes e kontrollon, dhe Foundry e kthen bashkë me `usage`.
7. **Shfaqja.** Aplikacioni ia kthen shfletuesit përgjigjen, emrin e modelit, numrin e tokenave dhe kohën.

## 2.3 Rolet (RBAC) në këtë projekt

**RBAC** (Role-Based Access Control) do të thotë që hyrja jepet sipas formulës **kush + çfarë roli + ku (scope)**.

| Kush (principal) | Roli | Ku (scope) | Pse |
|---|---|---|---|
| Managed Identity e Web App | Cognitive Services OpenAI User | Foundry resource | të thërrasë modelin, asgjë më shumë |
| Ju (përdoruesi që bën `apply`) | Cognitive Services OpenAI User | Foundry resource | të provoni modelin nga terminali (`az rest`) |
| Ju | Foundry User | Foundry resource | të punoni në portalin ai.azure.com (Playground, projekti) |

Pse **OpenAI User** dhe jo **Contributor**? Sepse aplikacioni duhet vetëm të *thërrasë* modelin, jo ta *fshijë* apo ta
*ndryshojë*. Ky është parimi **least privilege**: sa më pak leje, aq më i vogël dëmi nëse aplikacioni komprometohet.

Pse scope-i është **Foundry resource** dhe jo i gjithë subscription-i? Për të njëjtën arsye: roli vlen vetëm për këtë
Foundry, jo për Foundry-të e studentëve të tjerë.

## 2.4 Vendimet e dizajnit

| Vendimi | Alternativa | Pse zgjodhëm këtë |
|---|---|---|
| Managed Identity, pa API key | çelës në `app_settings` ose Key Vault | nuk ka çfarë të rrjedhë në GitHub apo në log; nuk ka rotacion çelësash |
| `local_auth_enabled = false` | çelësat aktivë "për çdo rast" | edhe nëse dikush e merr çelësin, nuk funksionon |
| Rol minimal (OpenAI User) | Contributor / Owner | aplikacioni nuk mund ta fshijë apo ndryshojë Foundry |
| Kapacitet i ulët (2K TPM, maks. 5K) | kapacitet i lartë | edhe nëse aplikacioni abuzohet, kostoja në minutë është e kufizuar |
| `max_completion_tokens` + kufi 500 shkronja | pa kufi | çdo pyetje ka tavan kostoje |
| GlobalStandard | Standard rajonal / Provisioned | kuotë më e madhe, pa kosto fikse; të dhënat mund të përpunohen në rajone të tjera |
| Web App F1 | Container Apps, Functions | falas, e njohur nga mësimi 2 |
| REST i thjeshtë në aplikacion | SDK `Azure.AI.OpenAI` | shihet qartë çfarë dërgohet dhe çfarë kthehet |
| Etiketa `skadon` | pa etiketa | pastrimi automatik i burimeve të harruara |

## 2.5 Çfarë nuk përfshihet (zgjerime të mundshme)

| Zgjerimi | Çfarë sjell |
|---|---|
| **Azure AI Search** (RAG) | asistenti përgjigjet nga dokumentet e fakultetit (rregullore, orar) |
| **Agjentë në Foundry** | modeli thërret mjete (p.sh. kërkim, kod) për të kryer detyra |
| **Application Insights** | monitorim: kohë përgjigjeje, gabime, tokena në kohë reale |
| **App Service Authentication** | vetëm studentët e fakultetit mund ta përdorin faqen |
| **Private Endpoint** | Foundry nuk arrihet nga interneti, vetëm nga rrjeti privat |

Të gjitha shtohen mbi të njëjtin Foundry dhe Project, pa e prishur atë që kemi.

## 2.6 Kontrolloni veten

1. Vizatoni me dorë rrjedhën e një pyetjeje, me 5 shigjeta. Ku hyn Entra ID?
2. Çfarë kodi HTTP merr aplikacioni nëse fshini rolin e tij? Pse?
3. Pse deployment-i nuk vendoset brenda Project-it?
4. Jepni një shembull të "least privilege" nga ky projekt.

Vazhdoni te [03-terraform.md](03-terraform.md).
