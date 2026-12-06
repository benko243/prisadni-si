# Prisadni si

**Spolujazda do školy pre stredoškolákov na Slovensku. Za cenu benzínu.**

Projekt SOČ, odbor 11 – Informatika.

👉 Appka: https://benko243.github.io/prisadni-si/

## Čo appka rieši
Stredoškoláci každý deň dochádzajú na krátke lokálne trasy, napríklad z Kežmarku, Svitu alebo Liptovského Mikuláša do škôl v Poprade. Prisadni si spája študentov, ktorí idú rovnakým smerom. Ušetria čas aj peniaze a ráno je na cestách menej áut.

## Hlavné funkcie
- **Uzavretá komunita:** prihlásenie e-mailom s overovacím kódom alebo odkazom. Školský e-mail overí študenta hneď, pri súkromnom e-maile schvaľuje číslo ISIC správca.
- **Vek a vodičák:** jazdy môžu ponúkať len vodiči od 18 rokov s vodičským preukazom. Neplnoletí spolujazdci potrebujú súhlas rodiča.
- **Cenový strop:** cena je len podiel na benzíne (km × spotreba × cena paliva ÷ 2) a najviac 3 €. Nejde o taxislužbu, platby prebiehajú priamo medzi študentmi (hotovosť, Revolut, Viamo).
- **Zastávky po trase:** algoritmus navrhne obce, ktoré ležia na spojnici štartu a cieľa. Cena aj čas odchodu sa prepočítajú podľa miesta nástupu.
- Rezervácie, chat s vodičom, upozornenia, hlásenie meškania, potvrdenie jazdy, hodnotenia vodičov, blokovanie a nahlasovanie používateľov.
- **Štatistiky dopadu:** ušetrené autá, CO₂, peniaze a kilometre. Linková mapa vie zobraziť aj trasy, ktoré prechádzajú hranicou kraja.
- **GDPR:** súhlas so spracovaním údajov, export vlastných údajov a zmazanie účtu.

## Dáta
- 2 774 obcí a častí obcí so súradnicami: OpenStreetMap, cez [drakh/slovakia-gps-data](https://github.com/drakh/slovakia-gps-data).
- 700 stredných škôl (štátne, súkromné, cirkevné): sieť škôl [CVTI SR](https://www.cvtisr.sk/) (stav október 2026).

## Technológie
- Frontend: jeden HTML súbor (HTML, CSS, JavaScript) optimalizovaný pre mobil, hosting GitHub Pages.
- Backend: [Supabase](https://supabase.com) (PostgreSQL, prihlasovanie, realtime), server v EÚ.
- Bezpečnosť: Row Level Security pravidlá v `schema.sql`. Každý môže meniť len svoje dáta, overenie študenta mení len správca.
