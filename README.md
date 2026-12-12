# Server Room

Gestionale idle in 3D: si parte da un vecchio PC in camera da letto e si costruisce, un cliente alla volta, una piccola sala server. Questa è la **demo delle fasi 0–4** descritta in [SERVER_ROOM.md](SERVER_ROOM.md); lo stato reale del lavoro è in [PROGRESS.md](PROGRESS.md).

## Versione di Godot (fissata)

**Godot 4.7.2 stable** (`4.7.2.stable.official.ed1daf0bf`), renderer **Mobile**, solo GDScript tipizzato. Nessun plugin. Modelli, materiali, icone e suoni sono generati dal codice del progetto; gli unici asset esterni sono i caratteri Work Sans e Nothing You Could Do (licenza OFL, in `ui/fonts/`). Se distribuisci il gioco, includi anche la cartella `build/windows/licenze/`.

Eseguibili usati su questa macchina:

| Uso | Percorso |
|---|---|
| Editor / gioco | `C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe` |
| Console (test, export, log) | `C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe` |

Se Godot si trova altrove, cambia solo la variabile `$godot` nei comandi qui sotto.

## Comandi (PowerShell, dalla cartella del progetto)

```powershell
$godot = "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe"
```

Importazione (prima apertura o dopo aver aggiunto risorse):

```powershell
& $godot --headless --path . --import
```

Aprire il progetto nell'editor:

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path . -e
```

Avviare il gioco senza editor:

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path .
```

Test automatici senza finestra (simulazione, salvataggi, bilanciamento, testi, avvio della scena principale). Codice di uscita 0 se tutto passa, 1 altrimenti:

```powershell
& $godot --headless --path . -s res://tests/run_tests.gd; "exit code: $LASTEXITCODE"
```

Ritmo della partita con un giocatore automatico, due ore simulate su quattro semi casuali:

```powershell
& $godot --headless --path . -s res://tests/campaign.gd
```

Controllo di compilazione di tutti gli script:

```powershell
& $godot --headless --path . -s res://tests/check_scripts.gd
```

Cattura delle schermate di verifica (finestra reale, partita scriptata in un salvataggio separato `user://capture/`, non tocca la partita del giocatore):

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path . --resolution 1440x900 -- --capture=docs/screenshots
```

Altre risoluzioni: aggiungi per esempio `--resolution 1280x720 -- --capture=docs/screenshots/risoluzioni --prefix=1280x720_`.

Export Windows x86_64 (preset `Windows Desktop` in `export_presets.cfg`, uscita in `build/windows/`):

```powershell
New-Item -ItemType Directory -Force build\windows | Out-Null
& $godot --headless --path . --export-release "Windows Desktop" build/windows/ServerRoom.exe
```

> **Stato export:** eseguito e provato il 13/12/2026. Il gioco si avvia da `build\windows\ServerRoom.exe`; `ServerRoom.pck` deve restare nella stessa cartella. I template ufficiali 4.7.2 sono in `%APPDATA%\Godot\export_templates\4.7.2.stable\` (solo Windows x86_64). Su un altro PC di sviluppo: *Editor → Manage Export Templates → Download and Install*.

## Salvataggi e impostazioni

- Partita: `%APPDATA%\Godot\app_userdata\Server Room\save.json` con backup `save.bak.json`. Un file corrotto viene rinominato e messo da parte (`*.corrupt.<timestamp>`), mai cancellato.
- Impostazioni: `settings.cfg` nella stessa cartella.
- Le schermate di cattura usano `user://capture/`.

## Controlli

- **Clic** su un oggetto della stanza (macchina, rack, zona, modem, quadro, posto libero): lo seleziona e apre il suo pannello.
- **Trascina** su uno spazio vuoto: sposta la vista. **Rotella**: zoom. Pulsante *Centra stanza* nel pannello *Stanza* (barra di navigazione in basso).
- **Spazio**: pausa / riprendi. **1** e **3**: velocità 1× e 3×. **Esc**: chiude il pannello o apre il menu.

## Struttura

| Cartella | Contenuto |
|---|---|
| `sim/` | Stato di gioco, contenuti e simulazione a tick fissi (nessuna dipendenza da scene) |
| `services/` | Salvataggio con backup, localizzazione, impostazioni, audio procedurale |
| `world/` | Diorama 3D: mesh procedurali, materiali PBR, shader, camera, luci, tower, monitor |
| `ui/` | HUD vettoriale: tema, icone, barre, grafico, pannelli e menu |
| `data/` | `demo.json` (numeri della demo) e `locale/it.json` (tutte le stringhe) |
| `tests/` | Runner headless, test numerici, simulatore di bilanciamento, anteprima visiva |
| `docs/screenshots/` | Schermate catturate dal gioco reale |
