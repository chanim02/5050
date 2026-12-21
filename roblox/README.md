# Klikk-simulator (Roblox)

Et enkelt simulator-spill for Roblox, laget i Luau.

## Hva spillet har

- **Klikk for mynter**: en stor gul knapp nederst på skjermen.
- **Butikk**: *Sterkere klikk* (+1 mynt per klikk) og *Auto-klikker* (+1 mynt per sekund).
  Prisen øker for hvert nivå.
- **Egg og kjæledyr**: åpne egg for 250 mynter. Du får et av fem kjæledyr, fra Hund (vanlig)
  til Enhjørning (legendarisk, 1 %). De 3 beste kjæledyrene ganger opp inntekten din.
- **Rebirth**: start på nytt med mynter og oppgraderinger, men behold kjæledyrene og få +50 %
  mynter for alltid. Hver rebirth koster 3 ganger mer enn den forrige.
- **Ledertavle**: mynter og rebirths vises i spillerlisten øverst til høyre.
- **Lagring**: fremgangen lagres automatisk (hvert minutt og når du går ut).
- **Juks-sikring**: serveren bestemmer alt, og godtar maks 15 klikk i sekundet.

## Filer

| Fil | Type i Studio | Plassering i Studio |
| --- | --- | --- |
| `src/shared/Config.luau` | ModuleScript med navnet `Config` | ReplicatedStorage > mappe `Shared` |
| `src/server/Main.server.luau` | Script | ServerScriptService |
| `src/client/UI.client.luau` | LocalScript | StarterPlayer > StarterPlayerScripts |

Hele brukergrensesnittet lages med kode, så du trenger ikke tegne noe selv.

## Slik får du det inn i Roblox Studio

### Alternativ A: kopier og lim inn (enklest)

1. Åpne Roblox Studio og lag et nytt sted (f.eks. *Baseplate*).
2. **Config**: i Explorer, høyreklikk **ReplicatedStorage** → *Insert Object* → **Folder**.
   Kall mappen `Shared`. Høyreklikk mappen → *Insert Object* → **ModuleScript**, kall den
   `Config`, og lim inn innholdet fra `src/shared/Config.luau`.
3. **Server**: høyreklikk **ServerScriptService** → *Insert Object* → **Script**.
   Lim inn innholdet fra `src/server/Main.server.luau`.
4. **Klient**: åpne **StarterPlayer**, høyreklikk **StarterPlayerScripts** → *Insert Object* →
   **LocalScript**. Lim inn innholdet fra `src/client/UI.client.luau`.
5. Trykk **Play** for å teste.

Navnene `Shared` og `Config` må stemme nøyaktig, ellers finner ikke skriptene hverandre.

### Alternativ B: Rojo (for de som koder i VS Code)

Med [Rojo](https://rojo.space) installert, kjør dette fra `roblox/`-mappen:

```
rojo serve
```

Koble til med Rojo-pluginen i Studio. `default.project.json` sier hvor filene skal ligge.

## Slå på lagring

Lagring bruker DataStore, som må slås på for hvert spill:

1. Publiser spillet: *File* → *Publish to Roblox*.
2. Gå til *Home* → **Game Settings** → **Security**.
3. Slå på **Enable Studio Access to API Services** og trykk *Save*.

Uten dette fungerer spillet, men fremgangen blir ikke lagret (du ser en advarsel i Output).

## Endre spillet

Alle tall ligger i `Config.luau`. Noen ideer:

- Gjør spillet raskere eller tregere: endre `BaseCost` og `CostGrowth` på oppgraderingene.
- Nytt kjæledyr: legg til en linje i `Config.Pets` med navn, sjeldenhet, multiplier, vekt og farge.
- Ny oppgradering: legg til en i `Config.Upgrades`. Butikken viser den automatisk, men du må
  selv bestemme hva den gjør i `GetCoinsPerClick` eller `GetCoinsPerSecond`.
- Endrer du hvordan dataen er bygd opp, bytt `DATASTORE_NAME` i `Main.server.luau`
  (f.eks. til `KlikkSimulator_v2`) for å starte alle på nytt.
