<p align="center">
  <img src="docs/banner.png" alt="Orar UTCN" width="100%">
</p>

<p align="center">
  <a href="https://github.com/Luca0014/Orar-UTCN-App/releases/latest/download/Orar.ipa"><img src="https://img.shields.io/badge/Descarcă-Orar.ipa-4F46E5?style=for-the-badge&logo=apple&logoColor=white" alt="Descarcă Orar.ipa"></a>
</p>

<p align="center">
  <a href="https://github.com/Luca0014/Orar-UTCN-App/releases/latest"><img src="https://img.shields.io/github/v/release/Luca0014/Orar-UTCN-App?label=versiune&color=7C3AED&style=flat-square" alt="Versiune"></a>
  <img src="https://img.shields.io/badge/iOS-18%2B-111?style=flat-square&logo=apple" alt="iOS 18+">
  <img src="https://img.shields.io/badge/SwiftUI-nativ-F05138?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI">
  <a href="https://github.com/Luca0014/Orar-UTCN-App/actions/workflows/data.yml"><img src="https://img.shields.io/github/actions/workflow/status/Luca0014/Orar-UTCN-App/data.yml?label=orar%20actualizat&style=flat-square" alt="Orar actualizat"></a>
  <a href="https://github.com/Luca0014/Orar-UTCN-App/releases"><img src="https://img.shields.io/github/downloads/Luca0014/Orar-UTCN-App/total?label=descărcări&color=DB2777&style=flat-square" alt="Descărcări"></a>
</p>

<p align="center">
  <b>Orarul tău de la Universitatea Tehnică din Cluj-Napoca, într-o aplicație nativă pentru iPhone.</b><br>
  Pe zile, pe săptămână, cu sălile pe hartă și notificări când facultatea schimbă orarul.<br>
  Pentru <b>toate cele 9 facultăți</b>: Automatică, Calculatoare, IE, ETTI, ARMM, Construcții, Instalații, IIRMP, IMM.
</p>

<br>

<p align="center">
  <img src="docs/galerie.png" alt="Capturi din aplicație" width="100%">
</p>

## ✨ Ce face

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>📅 Ziua ta dintr-o privire</h3>
      Câte o zi pe ecran, glisezi între zile. Cardul de sus îți arată ora în curs, cu bară de progres,
      sau cât mai e până la următoarea. Orele trecute se estompează, pauzele lungi sunt marcate.
      <br><br>
      <h3>🗓️ Toată săptămâna</h3>
      O grilă ca în Calendar, cu linie roșie la ora curentă. Comuți între săptămâna curentă, impară și pară.
      Paritatea se calculează singură, cu zilele libere, vacanța și sesiunea.
      <br><br>
      <h3>🔔 Afli când se schimbă orarul</h3>
      Primești o notificare când facultatea modifică orarul grupei tale. Opțional, amintiri cu câteva minute
      înainte de fiecare oră.
    </td>
    <td width="50%" align="center">
      <img src="docs/phone-saptamana-dark.png" width="300" alt="Săptămâna">
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/phone-detaliu-light.png" width="300" alt="Detaliile unei ore">
    </td>
    <td width="50%" valign="top">
      <h3>📍 Sala, pe hartă</h3>
      Atingi o oră și vezi tot: când e, în ce săptămâni, cine o predă, sala și clădirea pe hartă,
      cu un buton spre Apple Maps.
      <br><br>
      <h3>🎛️ Doar ce te interesează</h3>
      Alegi grupa și semigrupa, ascunzi modulul pedagogic, facultativele sau complementele
      și alegi limba străină.
      <br><br>
      <h3>✈️ Merge și offline</h3>
      Ultima versiune a orarului rămâne salvată pe telefon.
    </td>
  </tr>
</table>

## 🌗 Luminos sau întunecat, cum vrei tu

<table>
  <tr>
    <td width="55%" align="center">
      <img src="docs/luminos-intunecat.png" width="100%" alt="Mod luminos și întunecat">
    </td>
    <td width="45%" valign="middle">
      Din <b>Setări → Aspect</b> alegi <b>Automat</b> (ca telefonul), <b>Luminos</b> sau <b>Întunecat</b>,
      independent de setarea sistemului.
      <br><br>
      <img src="docs/phone-setari-light.png" width="220" alt="Setări">
    </td>
  </tr>
</table>

## 📲 Instalare

Aplicația nu e în App Store. Se instalează gratuit prin **sideload**, cu Apple ID-ul tău:

| Pas | Ce faci |
| :-: | --- |
| **1** | Descarcă **[Orar.ipa](https://github.com/Luca0014/Orar-UTCN-App/releases/latest/download/Orar.ipa)** (mereu ultima versiune). |
| **2** | Instalează-l cu **[AltStore](https://altstore.io)** / **[SideStore](https://sidestore.io)** (de pe telefon) sau **[Sideloadly](https://sideloadly.io)** (de pe Mac/Windows, cu cablu). |
| **3** | Pe iPhone: **Setări → General → VPN și gestionare dispozitive** → ai încredere în Apple ID-ul tău. |
| **4** | Activezi **Setări → Confidențialitate și securitate → Mod dezvoltator** și repornești telefonul. |

> [!TIP]
> Cu un Apple ID gratuit, aplicația trebuie re-semnată la 7 zile. AltStore și SideStore o fac singure, în fundal.

## ⚙️ Cum funcționează

```mermaid
flowchart LR
    A["🏫 Site-urile facultăților<br/>PDF · Excel · EduPage"] -->|din oră în oră| B["⚙️ server/<br/>GitHub Actions"]
    B -->|JSON| C["🌐 GitHub Pages<br/>luca0014.github.io/Orar-UTCN-App"]
    C --> D["📱 Aplicația"]
    E["🛟 utcna.pages.dev<br/>(rezervă)"] -.->|dacă serverul nu răspunde| D
```

- **`server/`** descarcă orarele oficiale și le transformă în JSON, cu parserul open source
  [Fane-dinte/Orar-UTCN](https://github.com/Fane-dinte/Orar-UTCN) (MIT, vezi `server/LICENSE`).
  Workflow-ul [Actualizeaza orarele](.github/workflows/data.yml) rulează din oră în oră și publică
  doar când s-a schimbat ceva.
- **Aplicația** citește de pe GitHub Pages; dacă serverul nu răspunde, trece automat pe `utcna.pages.dev`.
- La fiecare modificare a aplicației, [Construieste aplicatia iOS](.github/workflows/ios.yml) face un IPA nou
  și îl publică la [Releases](https://github.com/Luca0014/Orar-UTCN-App/releases).

<details>
<summary><b>🛠️ Dezvoltare</b></summary>

<br>

Ai nevoie de Xcode și [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
xcodegen generate            # creează Orar.xcodeproj din project.yml
open Orar.xcodeproj          # rulezi în simulator
./scripts/build-ipa.sh       # -> build/Orar.ipa
```

Datele, local (Node 22 + Python 3 cu `pdfplumber`):

```bash
cd server && npm ci && pip install -r pdf/requirements.txt
node scripts/build.mjs --fetch   # -> server/public/data/*.json
```

Reparațiile parserului din proiectul original se aduc copiind în `server/` fișierele schimbate din
`lib/`, `scripts/` și `pdf/` ale [Fane-dinte/Orar-UTCN](https://github.com/Fane-dinte/Orar-UTCN).

| Fișier | Ce conține |
| --- | --- |
| `Orar/Models.swift` | formatul JSON (facultăți, grupe, ore, modificări) |
| `Orar/CalendarLogic.swift` | săptămâna din semestru, paritate, zile libere, vacanță |
| `Orar/Store.swift` | descărcare, rezervă, cache offline, filtre, detectarea schimbărilor |
| `Orar/Notifications.swift` | notificări la schimbare și amintiri înainte de oră |
| `Orar/Theme.swift` | culori, aspect luminos/întunecat, componente comune |
| `Orar/Views/` | ecranele |
| `server/` | parserul orarelor și datele JSON |

</details>

<details>
<summary><b>⚠️ Limitări</b></summary>

<br>

- Fără cont de developer plătit nu există push notifications reale. Verificarea în fundal o programează iOS
  (de câteva ori pe zi, mai rar dacă nu deschizi aplicația); la fiecare deschidere se verifică imediat.
- Dacă o facultate își schimbă formatul orarului, parserul poate avea nevoie de reparații;
  până atunci rămâne ultima versiune bună.

</details>

---

<p align="center">
  <sub>Nu este o aplicație oficială UTCN. În caz de diferențe, orarul oficial al facultății are prioritate.<br>
  Datele orarelor sunt extrase cu <a href="https://github.com/Fane-dinte/Orar-UTCN">Orar-UTCN</a> de Fane-dinte (MIT).</sub>
</p>
