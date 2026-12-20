# BattleGraph

Ťahová hra pre dvoch hráčov v MATLABe inšpirovaná hrou Graphwar. Hráči sa striedajú
a strieľajú na seba zadaním matematickej funkcie. Strela letí po jej grafe.

Semestrálna práca z predmetu Softvérové nástroje pre biomedicínsku informatiku.

## Pravidlá

- Každý hráč má nastavený počet HP (predvolene 3). Kto začína, určí minca.
- Zásah uberie súperovi 1 HP a zasiahnutý sa presunie na nové miesto.
- Pri stave 1 HP : 1 HP začína deathmatch. Po každom minutí sa hráči priblížia,
  prvý zásah vyhráva.
- `x` je vzdialenosť od strelca smerom k súperovi. Povolené sú `+ - * / ^`, zátvorky,
  `sin cos tan exp log sqrt abs` a `pi`.

## Funkcie

- hlavné menu (mená hráčov, mapa, HP, obtiažnosť náhľadu)
- náhodné aj predvytvorené mapy, deathmatch mapy s posunom hráčov po minutí
- function builder, náhľad dráhy, poloha súpera a kurzora, nápoveda
- editor máp (ukladanie do JSON)
- história zápasov (CSV) so štatistikami a grafmi

## Požiadavky zadania

| Požiadavka | Kde |
|---|---|
| GUI | `main.m`, `GameGUI`, `MapEditor`, `HistoryViewer` |
| OOP, min. 4 triedy, dedičnosť | 14 tried, dedičnosť `GameObject` → `Player`, `Obstacle` a `GameMap` → `StandardMap` → `RandomMap`, `GameMap` → `DeathmatchMap` |
| funkcie, cykly, podmienky | výpočet a kolízie strely (`Shot`), herná logika (`Game`), generovanie máp |
| práca so súbormi | mapy v JSON (`maps/`), história zápasov v CSV (`data/`) |
| vizualizácia grafov | graf strely v hre, štatistiky v histórii zápasov |
