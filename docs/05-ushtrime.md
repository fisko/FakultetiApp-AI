# 5. Ushtrime

Bëni ato në `hapi-3-webapp` (pas demos). Pas çdo ndryshimi: `terraform plan` (lexoni!), pastaj `terraform apply`.

## Niveli 1: lexim dhe teori

1. Në portal, hapni Foundry resource dhe gjeni endpoint-in. Krahasojeni me `terraform output foundry_endpoint`.
2. Pse `local_auth_enabled = false`? Çfarë do të ndodhte nëse do ta vendosnit `true` dhe do ta ruanit çelësin në GitHub?
3. Cili është ndryshimi mes **Foundry resource**, **Project** dhe **deployment**? Vizatojeni me fjalët tuaja.
4. Çfarë është një token (në kuptimin e AI)? Pse ka tavan `max_completion_tokens`?

## Niveli 2: ndryshime të vogla

5. Ndryshoni **prompt-in e sistemit** në `app/Program.cs` që asistenti të flasë si profesor strikt. Publikojeni (`deploy-app.ps1`).
6. Uleni kapacitetin në `modeli_kapaciteti = 5`. Çfarë tregon `plan` (ndryshim vendi apo rikrijim)?
7. Provoni `modeli_kapaciteti = 500`. Çfarë ndodh dhe pse (shihni `validation`)?
8. Shtoni një variabël `projekti_pershkrimi` dhe përdoreni te `description` e Project-it.
9. Shtoni një **output** me lidhjen e playground-it ose të portalit.

## Niveli 3: siguri dhe role

10. Hiqni `azurerm_role_assignment.app_openai`, bëni `apply` dhe provoni faqen. Çfarë gabimi merrni? Rikthejeni.
11. Provoni nga terminali me një përdorues pa rol (ose pasi fshini rolin `une_openai`). Çfarë kodi kthen?
12. Pse jepet roli te Foundry resource (scope) dhe jo te e gjithë subscription-i? Çfarë është "least privilege"?

## Niveli 4: modeli dhe aplikacioni

13. Ndërroni modelin me `gpt-5.4-mini` (kontrolloni versionin me `az cognitiveservices model list`). Krahasoni cilësinë dhe kohën.
14. Shtoni te faqja një listë me 3 pyetje shembull që klikohen.
15. Shtoni te `Program.cs` një kufi: refuzoni pyetjet që nuk lidhen me informatikën (me prompt-in e sistemit).
16. Hapni **Playground** në https://ai.azure.com dhe provoni të njëjtat pyetje. Çfarë ndryshon midis playground dhe aplikacionit tuaj?

## Niveli 5: kosto dhe pastrim

17. Në portal: **Cost Management** → shikoni koston e grupit tuaj. A ka kosto për Foundry pa përdorim?
18. Vendosni `skadon = "<data pas 3 ditësh>"` dhe vërtetoni te Resource Group që etiketa u shtua.
19. Bëni `terraform destroy`; kontrolloni që grupi u fshi. Pastaj `apply` përsëri: sa zgjati?

## Ushtrime sfiduese (opsionale)

- Shtoni **Azure AI Search** me disa dokumente dhe bëni që asistenti të përgjigjet nga to (RAG).
- Krijoni një **agjent** në Foundry portal dhe thirreni nga aplikacioni.
- Shtoni workflow në GitHub që bën `terraform plan` në çdo pull request (shih `.github/workflows/terraform.yml`).

## Pyetje teorike

1. Çfarë është një Managed Identity dhe pse është më e sigurt se fjalëkalimi?
2. Çfarë është RBAC? Jepni një shembull nga ky projekt.
3. Pse Terraform vendos Foundry para Project-it, pa e shkruar ne renditjen?
4. Pse nuk e shkruajmë çelësin e API në kod, as në `app_settings`?
5. Çfarë ndodh me koston nëse asnjë nuk e përdor aplikacionin?
