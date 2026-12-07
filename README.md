# Orar UTCN – aplicație iOS

Orarul tău de la UTCN Cluj, într-o aplicație nativă pentru iPhone: pe zile, pe săptămână, cu săli pe hartă
și notificări când facultatea schimbă orarul. Merge pentru **toate facultățile** (Automatică, Calculatoare,
IE, ETTI, ARMM, Construcții, Instalații, IIRMP, IMM).

> Nu este o aplicație oficială UTCN. În caz de diferențe, orarul oficial are prioritate.

## Instalare (iPhone, iOS 18+)

Aplicația nu e în App Store, se instalează prin **sideload**, gratuit, cu Apple ID-ul tău:

1. Descarcă **[Orar.ipa](https://github.com/Luca0014/Orar-UTCN-App/releases/latest/download/Orar.ipa)**
   (ultima versiune, din [Releases](https://github.com/Luca0014/Orar-UTCN-App/releases)).
2. Instalează-l cu una dintre aplicațiile:
   - **[AltStore](https://altstore.io)** sau **[SideStore](https://sidestore.io)** – reînnoiesc singure semnătura;
   - **[Sideloadly](https://sideloadly.io)** – de pe Mac sau Windows, cu iPhone-ul legat prin cablu.
3. Pe iPhone: **Setări → General → VPN și gestionare dispozitive** → ai încredere în Apple ID-ul tău.
4. Pe iOS 16+ activezi și **Setări → Confidențialitate și securitate → Mod dezvoltator**.

Cu un Apple ID gratuit, aplicația trebuie re-semnată la 7 zile (AltStore/SideStore o fac automat).

## Ce face

- **Orar**: o zi pe ecran, glisezi între zile; cardul „Acum” arată ora în curs sau următoarea.
  Săptămâna pară/impară se calculează singură (cu zile libere, vacanță, sesiune).
- **Săptămâna**: grilă ca în Calendar, pentru săptămâna curentă, impară sau pară.
- **Detalii oră**: sala pe hartă, profesor, săptămâni, textul original din orar.
- **Modificări**: ce s-a schimbat recent în orarul grupei tale.
- **Notificări** când se schimbă orarul + amintiri opționale înainte de fiecare oră.
- **Setări**: grupa, semigrupa, ascunderea orelor opționale, limba străină.
- Funcționează offline cu ultima versiune descărcată.

## Cum funcționează

```
site-urile facultăților ──► server/ (GitHub Actions, din oră în oră) ──► GitHub Pages ──► aplicația
                              PDF, Excel, EduPage → JSON              luca0014.github.io/Orar-UTCN-App/data/
```

- **`server/`** descarcă orarele oficiale și le transformă în JSON. Codul vine din
  [Fane-dinte/Orar-UTCN](https://github.com/Fane-dinte/Orar-UTCN) (licență MIT, vezi `server/LICENSE`).
  Workflow-ul **Actualizeaza orarele** (`.github/workflows/data.yml`) îl rulează din oră în oră și
  publică datele pe GitHub Pages doar când s-a schimbat ceva.
- **Aplicația** citește de pe GitHub Pages. Dacă serverul nu răspunde, folosește automat
  `utcna.pages.dev`. Serverul se poate schimba din **Setări → Avansat**.
- La fiecare modificare a aplicației, workflow-ul **Construieste aplicatia iOS** (`.github/workflows/ios.yml`)
  construiește un IPA nesemnat și îl publică la Releases.

## Dezvoltare

Ai nevoie de Xcode și [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
xcodegen generate            # creează Orar.xcodeproj din project.yml
open Orar.xcodeproj          # rulezi în simulator
./scripts/build-ipa.sh       # -> build/Orar.ipa
```

Datele local (Node 22 + Python 3 cu `pdfplumber`):

```bash
cd server && npm ci && pip install -r pdf/requirements.txt
node scripts/build.mjs --fetch   # -> server/public/data/*.json
```

Pentru reparațiile parserului din proiectul original:

```bash
git remote add upstream https://github.com/Fane-dinte/Orar-UTCN.git && git fetch upstream
```

apoi copiezi în `server/` fișierele schimbate din `lib/`, `scripts/` și `pdf/`.

| Fișier | Ce conține |
| --- | --- |
| `Orar/Models.swift` | formatul JSON (facultăți, grupe, ore, modificări) |
| `Orar/CalendarLogic.swift` | săptămâna din semestru, paritate, zile libere, vacanță |
| `Orar/Store.swift` | descărcare, rezervă, cache offline, filtre, detectarea schimbărilor |
| `Orar/Notifications.swift` | notificări la schimbare și amintiri înainte de oră |
| `Orar/Theme.swift` | culori și componente comune |
| `Orar/Views/` | ecranele |
| `server/` | parserul orarelor și datele JSON |

## Limitări

- Fără cont de developer plătit nu există push notifications reale; verificarea în fundal o programează
  iOS (de câteva ori pe zi, mai rar dacă nu deschizi aplicația).
- Dacă o facultate își schimbă formatul orarului, parserul din `server/` poate avea nevoie de reparații;
  până atunci rămâne ultima versiune bună.
