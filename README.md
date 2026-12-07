# Orar – aplicație iOS

Aplicație nativă (SwiftUI, iOS 17+) pentru orarul UTCN, în stilul [Orar-UTCN](https://github.com/Fane-dinte/Orar-UTCN).

Datele vin de la serverul acelui proiect (`https://utcna.pages.dev/data/*.json`), care parsează automat
orarele oficiale (PDF, Excel, EduPage) ale tuturor facultăților și le actualizează din oră în oră.
Serverul se poate schimba din **Setări → Sursa datelor**.

## Ce face

- **Orar**: câte o zi pe ecran, glisezi stânga/dreapta între zile; săptămâna pară/impară și numărul
  săptămânii se calculează singure din structura anului universitar (zile libere, vacanță, sesiune).
- **Săptămâna**: toată săptămâna dintr-o privire (curentă / impară / pară / toate).
- **Modificări**: ce s-a schimbat recent în orarul grupei tale + link spre orarul oficial.
- **Setări**: grupa și semigrupa, ascunderea orelor opționale (modul pedagogic, facultative,
  complemente), limba străină, amintiri înainte de oră.
- **Notificări**: când orarul grupei tale se schimbă (verificat la fiecare deschidere și în fundal,
  când permite iOS), plus amintiri opționale cu 5–30 de minute înainte de fiecare oră.
- Funcționează offline cu ultima versiune descărcată.

## Cum obții IPA-ul (fără Mac cu Xcode)

La fiecare push, workflow-ul **Build iOS app** din GitHub Actions construiește
un `Orar.ipa` **nesemnat**:

1. GitHub → **Actions → Build iOS app** → ultima rulare → secțiunea **Artifacts** → `Orar-ipa`.
2. Dezarhivezi zip-ul și obții `Orar.ipa`.
3. Îl instalezi cu **Sideloadly**, **AltStore** sau **SideStore**, care îl semnează cu Apple ID-ul tău
   gratuit. Cu cont gratuit, aplicația trebuie re-semnată la 7 zile (AltStore/SideStore o fac automat).

Se poate porni și manual: **Actions → Build iOS app → Run workflow**.

## Build local (dacă instalezi Xcode)

```bash
brew install xcodegen
./scripts/build-ipa.sh        # -> build/Orar.ipa
```

Pentru dezvoltare: `xcodegen generate`, apoi deschizi `Orar.xcodeproj` în Xcode și rulezi în simulator.
Proiectul Xcode se generează din `project.yml`, de aceea nu e în git.

## Structură

| Fișier | Ce conține |
| --- | --- |
| `Orar/Models.swift` | formatul JSON (index, facultăți, grupe, ore, modificări) |
| `Orar/CalendarLogic.swift` | săptămâna din semestru, paritate, zile libere, vacanță |
| `Orar/Store.swift` | descărcare, cache offline, filtre, detectarea schimbărilor |
| `Orar/Notifications.swift` | notificări la schimbare și amintiri înainte de oră |
| `Orar/Views/` | ecranele |

## Limitări

- Fără cont de developer plătit nu există push notifications reale; verificarea în fundal o
  programează iOS (de obicei de câteva ori pe zi, mai rar dacă nu deschizi aplicația). Pentru
  anunțuri instant rămâne botul din folderul părinte.
- Datele depind de serverul Orar-UTCN; dacă acesta dispare, aplicația arată ultima versiune salvată.
