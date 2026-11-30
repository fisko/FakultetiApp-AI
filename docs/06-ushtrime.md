# 6. Ushtrime

> **Si të punoni:** bëjini në `hapi-3-webapp`, pas demos. Pas çdo ndryshimi Terraform: `terraform plan` (**lexojeni**),
> pastaj `terraform apply`. Pas çdo ndryshimi në `app/`: `deploy-app.ps1` (ose `dotnet run` lokalisht).
> Shënoni përgjigjet në një skedar `PERGJIGJET.md` në fork-un tuaj.

Simbolet: 🟢 e lehtë · 🟡 mesatare · 🔴 sfiduese

## Niveli 1: lexim dhe kuptim

1. 🟢 Në portal gjeni endpoint-in e Foundry. Krahasojeni me `terraform output foundry_endpoint`.
2. 🟢 Pse `local_auth_enabled = false`? Çfarë do të ndodhte nëse do ta vendosnit `true` dhe çelësi përfundonte në GitHub?
3. 🟢 Vizatoni me fjalët tuaja: **Foundry resource → Project → deployment**. Çfarë ndodh me të tjerët nëse fshini njërin?
4. 🟢 Bëni 3 pyetje në aplikacion: një të shkurtër, një të gjatë, një në anglisht. Shënoni tokenat. Çfarë vini re?

## Niveli 2: Terraform

5. 🟢 Ndryshoni `modeli_kapaciteti = 5`. Çfarë thotë `plan`: `~ update in-place` apo `-/+ replace`? Pse?
6. 🟢 Provoni `modeli_kapaciteti = 500`. Ku ndalet dhe pse? (shih `validation` te `variables.tf`)
7. 🟡 Shtoni variablin `projekti_pershkrimi` dhe përdoreni te `description` e Project-it. Shtoni një test që kontrollon vlerën.
8. 🟡 Shtoni output `playground_url` me lidhjen e playground-it.
9. 🟡 Vendosni `skadon = "<data pas 3 ditësh>"` dhe vërtetoni te Resource Group që etiketa u shtua.

## Niveli 3: siguria dhe rolet

10. 🟡 Komentoni `azurerm_role_assignment.app_openai`, bëni `apply` dhe provoni faqen. Çfarë mesazhi merrni? Gjejeni te
    `az webapp log tail`. Rikthejeni.
11. 🟡 Fshini rolin `une_openai` dhe provoni `az rest` nga 05-demo, hapi 5.4. Çfarë kodi merrni? Rikthejeni.
12. 🟢 Pse roli jepet në scope të Foundry dhe jo të gjithë subscription-it? Çfarë është *least privilege*?
13. 🟡 Merrni një token me `az account get-access-token --resource https://cognitiveservices.azure.com` dhe hapeni te
    https://jwt.ms. Gjeni `aud`, `oid` dhe `exp`. Kur skadon?

## Niveli 4: aplikacioni

14. 🟢 Ndryshoni **prompt-in e sistemit** që asistenti të flasë si profesor strikt. Publikojeni.
15. 🟢 Ekzekutoni aplikacionin **lokalisht** (04-aplikacioni, 4.9). Pse funksionon pa ndryshuar kodin?
16. 🟡 Vendosni `max_completion_tokens = 30` dhe bëni një pyetje të gjatë. Çfarë shfaqet? (shih `finish_reason`)
17. 🟡 Shtoni te faqja 3 pyetje shembull që klikohen dhe mbushin fushën.
18. 🟡 Bëni që asistenti të refuzojë pyetjet jashtë informatikës, vetëm me prompt-in e sistemit. Provoni ta "mashtroni".
19. 🔴 **Bisedë me kujtesë:** ruani historikun në shfletues dhe dërgoni gjithë mesazhet (`user`/`assistant`) çdo herë.
    Si rriten tokenat me çdo pyetje? Pse?

## Niveli 5: operimi

20. 🟢 Hapni `az webapp log tail` dhe bëni 5 pyetje. Sa tokena mesatarisht?
21. 🟡 Te Foundry → **Metrics** shikoni `Processed Inference Tokens`. A përputhet me shumën nga log-et?
22. 🟡 Ndaleni aplikacionin (`az webapp stop`). Çfarë tregon portali te **Health check** pas disa minutash? Riniseni.
23. 🟡 Ndërroni modelin me `gpt-5.4-mini` (kontrolloni versionin me `az cognitiveservices model list`). Krahasoni cilësinë,
    kohën dhe tokenat për të njëjtat 3 pyetje.

## Niveli 6: CLI kundrejt Terraform

24. 🟡 Lexoni `scripts/krahasim-cli.ps1` dhe gjeni ekuivalentin Terraform për çdo hap (tabela te 03-terraform, 3.8).
25. 🔴 Ekzekutojeni skriptin me `-Emri <emri>` (përdor grupin tuaj; emrat kanë `aicli-`, që të mos përplasen me Terraform),
    pastaj **përsëri**. Çfarë ndodh herën e dytë? Krahasojeni me `terraform apply` të dytë. Fshijini burimet me komandat që
    shfaq skripti në fund (**jo** `az group delete`!), përfshirë `purge`. Pse duhet purge këtu, por jo me Terraform?
26. 🟡 Sa komanda duhen në CLI për ta ndryshuar kapacitetin nga 10 në 20? Sa rreshta në Terraform?

## Niveli 7: pastrimi

27. 🟢 `terraform destroy`; vërtetoni se burimet AI u fshinë, grupi `rg-<emri>` **mbeti** dhe `list-deleted` është bosh.
    Pastaj `apply` përsëri: sa zgjati?

## Sfida (opsionale)

- 🔴 **RAG:** shtoni Azure AI Search me disa PDF të fakultetit dhe bëni që asistenti të përgjigjet prej tyre.
- 🔴 **Agjent:** krijoni një agjent në Foundry portal (me *Code Interpreter* ose *File Search*) dhe thirreni nga aplikacioni.
- 🔴 **Autentikim:** aktivizoni App Service Authentication me Entra ID, që vetëm studentët e tenant-it ta përdorin.
- 🔴 **Application Insights:** shtoni me Terraform dhe gjeni kohën mesatare të `/pyet`.

## Çfarë dorëzoni

- [ ] Lidhjen e fork-ut tuaj me ndryshimet (prompt, output, variabla, test).
- [ ] `PERGJIGJET.md` me përgjigjet e niveleve 1, 3, 5, 6.
- [ ] Një screenshot të aplikacionit me përgjigje dhe tokena.
- [ ] Output-in e `terraform test` (3+ passed).
- [ ] Konfirmimin që bëtë `terraform destroy`.

## Ndihmë

<details><summary>Ushtrimi 5</summary>

Kapaciteti është në `sku`; Azure e ndryshon në vend, pa rikrijim. Ndryshimi i `model.name` do të ishte rikrijim.
</details>

<details><summary>Ushtrimi 10</summary>

Faqja shfaq "Aplikacioni nuk ka leje te modeli"; log-u tregon `Foundry ktheu 401` (ose 403) me `PermissionDenied`.
</details>

<details><summary>Ushtrimi 19</summary>

Modeli nuk mban mend. Çdo kërkesë përmban gjithë bisedën, prandaj tokenat e hyrjes rriten me çdo pyetje. Kjo është arsyeja
pse aplikacionet reale e shkurtojnë historikun.
</details>

<details><summary>Ushtrimi 25</summary>

Herën e dytë skripti krijon burime **të reja** me prapashtesë tjetër (plani `plan-aicli-<emri>` rikthehet si "ekziston").
Fshirja me `az cognitiveservices account delete` e fshin Foundry vetëm "soft", ndërsa provider-i azurerm bën purge automatikisht.
</details>

## Pyetje teorike

1. Çfarë është një Managed Identity dhe pse është më e sigurt se një fjalëkalim?
2. Çfarë është RBAC? Jepni dy shembuj nga ky projekt.
3. Pse Terraform krijon Foundry para Project-it pa e shkruar ne renditjen?
4. Pse nuk e vendosim çelësin e API as në kod, as në `app_settings`, as në GitHub Secrets?
5. Sa kushton aplikacioni nëse askush nuk e përdor për një muaj? Pse?
6. Çfarë është `finish_reason` dhe pse aplikacioni duhet ta kontrollojë?

Vazhdoni te [07-kostot-siguria-fjalori.md](07-kostot-siguria-fjalori.md).
