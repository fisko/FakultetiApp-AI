# Për profesorin (shënime private)

## Çfarë është verifikuar realisht
- `terraform apply` i hapi-3 në subscription-in e klasës (`rg-ai-fisnik`, swedencentral): 10 burime.
- Re-plan: "No changes".
- Thirrje me Managed Identity (pa çelësa): `POST /pyet` ktheu përgjigje shqip.
- `scripts/deploy-app.ps1` punon në PowerShell 5.1.
- `terraform test` (mock): 3/3 kalojnë. `validate` për hapi-1/2/3.
- `terraform destroy`: 10 burime u fshinë; Foundry u spastrua automatikisht (asnjë soft-delete).

## Çfarë NUK është provuar
- Apply i veçuar i hapi-1 dhe hapi-2 (vetëm `validate`).
- Workflow-i GitHub Actions (nuk është ekzekutuar ende).
- Një student i vërtetë nga e para (lejet, kuota).

## Kostot dhe rreziqet
- Plan F1 = falas. Modeli `gpt-5.4-nano` paguhet për token (qindarka për demo).
- Aplikacioni është publik dhe pa login: kushdo me URL mund të shpenzojë token. Fshijeni pas mësimit ose mbajeni `kapaciteti` të ulët (10).
- Çdo student ka kuotë modeli të ndarë në nivel subscription (GlobalStandard, ~5000). 6 studentë x 10 është në rregull.
- Checkov raporton gjetje për Web App (auth, logging) dhe CMK: të pranuara (`soft_fail`).

## Kujdes (gjëra që ndryshojnë)
- Modelet çaktivizohen (gpt-4o-mini dha `ServiceModelDeprecating`). Kontrolloni: `az cognitiveservices model list -l swedencentral`.
- Roli `Azure AI User` tani quhet `Foundry User`.
- Studenti ka nevojë të krijojë role assignments (Owner/User Access Administrator në grupin e vet), përndryshe `apply` dështon te rolet.
- Provo me kohë: `az account set -s <subscription>` (az mund të kalojë në tenant tjetër).

## Ide për vazhdim
RAG me Azure AI Search, agjentë në Foundry, Content Safety, vlerësim modelesh, `dev`/`prod` me tfvars.

## Mbetjet nga mësimet e mëparshme
Ndalo PostgreSQL, rrotullo fjalëkalimet DB dhe çelësin e Storage, ktheji planet B1 në F1, hiqi rolet e përkohshme KV; Ardian/Arjeta/Clirim të rinisin Actions; Faton të bëjë setup-in përsëri.
