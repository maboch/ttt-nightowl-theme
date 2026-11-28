# Night Owl dla ttt

Motyw **Night Owl** dla edytora [ttt](https://tttedit.dev), odwzorowany na motywie
`nightowl` z [opencode](https://opencode.ai).

Repozytorium zawiera gotowy motyw oraz instalator, który można przenieść na inną
maszynę bez żadnych zależności poza `bash` i `python3`.

## Zawartość

```text
ttt-nightown-theme/
├── install.sh              # instalacja + aktywacja motywu
├── uninstall.sh            # deinstalacja + przywrócenie poprzedniego motywu
├── README.md
└── themes/
    └── nightowl.json       # motyw ttt
```

## Szybka instalacja

```sh
cd ttt-nightown-theme
./install.sh
```

Instalator:

1. kopiuje `themes/nightowl.json` do `~/.config/ttt/themes/nightowl.json`,
2. robi kopię zapasową podmienianego pliku motywu i `settings.json`,
3. ustawia `"theme": "nightowl"` w `settings.json`,
4. zapisuje poprzedni motyw w `~/.config/ttt/.ttt-nightowl-theme.json`.

Po instalacji wystarczy uruchomić `ttt`. Motyw można też wybrać ręcznie przez
**Options > Theme** lub **Switch Theme** w palecie poleceń.

### Opcje instalatora

```text
--config-dir DIR   katalog konfiguracji ttt (domyślnie $TTT_CONFIG_DIR lub ~/.config/ttt)
--settings FILE    plik settings.json do edycji
--no-activate      tylko instaluje motyw, nie zmienia aktywnego motywu
--dry-run          pokazuje planowane zmiany bez zapisywania
-h, --help         pomoc
```

Przykład dla niestandardowego katalogu:

```sh
./install.sh --config-dir "$HOME/.config/ttt-test"
```

## Deinstalacja

```sh
./uninstall.sh
```

Skrypt usuwa plik motywu i przywraca motyw, który był aktywny przed instalacją.
Jeśli nie da się go ustalić, ustawiany jest `default-dark`. Jeśli po instalacji
zmienisz motyw na inny, deinstalator nie nadpisze tego wyboru — usunie tylko
pliki Night Owl.

## Przenoszenie na inne maszyny

Skopiuj cały katalog (np. przez `scp`, pendrive albo repozytorium git) i uruchom
`./install.sh` na docelowej maszynie:

```sh
scp -r ttt-nightown-theme user@host:~/
ssh user@host 'bash ~/ttt-nightown-theme/install.sh'
```

Nie trzeba kopiować plików konfiguracji — instalator sam odnajdzie katalog ttt.
Na maszynie docelowej musi być zainstalowany `ttt` (testowano z `ttt v1.11.0`)
oraz `python3`.

## Instalacja ręczna

```sh
mkdir -p ~/.config/ttt/themes
cp themes/nightowl.json ~/.config/ttt/themes/nightowl.json
```

Następnie w `~/.config/ttt/settings.json` ustaw:

```json
{
  "theme": "nightowl"
}
```

Jeśli używasz zmiennej `TTT_CONFIG_DIR`, pliki należy umieścić w
`$TTT_CONFIG_DIR/themes/` i `$TTT_CONFIG_DIR/settings.json`.

## Paleta

Motyw bazuje na palecie Night Owl z opencode:

| Rola | Kolor |
| --- | --- |
| tło | `#011627` |
| panel / active line | `#0b253a` |
| tekst | `#d6deeb` |
| tekst wyciszony | `#5f7e97` |
| niebieski (primary) | `#82aaff` |
| cyjan (secondary) | `#7fdbca` |
| fiolet (accent) | `#c792ea` |
| zielony (success / typy) | `#c5e478` |
| żółty (warning / stringi) | `#ecc48d` |
| pomarańczowy (liczby) | `#f78c6c` |
| czerwony (błędy) | `#ef5350` |
| różowy | `#ff5874` |

Dodatkowo ustawione są kolory terminala, ikon plików, diffów, wyszukiwania,
diagnostyk i wszystkich sekcji składni obsługiwanych przez ttt.

## Dostosowanie

Motyw to zwykły plik JSON. Po zmianie `themes/nightowl.json` skopiuj go ponownie
do katalogu konfiguracji albo uruchom `./install.sh` jeszcze raz. ttt wczytuje
motyw przy starcie; przełączenie motywu w edytorze również odświeża podgląd.

Pełna dokumentacja formatu motywów ttt:
<https://tttedit.dev/guides/themes/>

## Źródła

- Night Owl — Sarah Drasner: <https://github.com/sdras/night-owl-vscode-theme>
- motyw `nightowl` z opencode: <https://github.com/sst/opencode>
- ttt: <https://github.com/eugenioenko/ttt>
