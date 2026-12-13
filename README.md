# Server Room

Gestionale idle in 3D: si parte da un vecchio PC in camera da letto e si costruisce, un cliente alla volta, una rete regionale. Questa è la **versione 0.5.1 per il playtest della fase 5** descritta in [SERVER_ROOM.md](SERVER_ROOM.md); lo stato reale del lavoro è in [PROGRESS.md](PROGRESS.md).

## Versione di Godot (fissata)

**Godot 4.7.2 stable** (`4.7.2.stable.official.ed1daf0bf`), renderer **Mobile**, solo GDScript tipizzato. Nessun plugin. Modelli, materiali, icone e suoni sono generati dal codice del progetto; gli unici asset esterni sono i caratteri Outfit, National Park, Work Sans e Nothing You Could Do (licenza OFL, in `ui/fonts/`). Se distribuisci il gioco, includi anche la cartella `build/windows/licenze/`.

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

Ritmo della partita con un giocatore automatico, quattro semi dalla vittoria in camera fino al finale, con limite di quattro ore simulate:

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

## Fase 5

Dalla sala server apri **Stanza → Gestione avanzata** per personale, UPS e regole. Autorizza il tecnico dalle schede delle macchine. In **Stanza** scegli una zona per vedere i watt residui, le temperature previste e spostare ventole e climatizzatori.

Con tre rack contenenti almeno un nodo ciascuno, 45 di reputazione e 12.000 cr, apri **Acquisti** e pianifica il datacenter. Nel laboratorio imposta la quota CPU e premi **Applica quota CPU**. Continuità I e reputazione 60 aprono i critici. La firma assegna una riserva compatibile. Dopo due critici conclusi con successo puoi aprire la sede regionale per 35.000 cr. Acquista i nodi regionali dal foglio di gestione e sblocca Continuità II per le repliche tra sedi.

Per il finale prepara tre critici, controlla il rinnovo, crea le riserve regionali e prova la simulazione. La prova su copia usa le scelte già fatte. Nella sfida puoi ancora spostare i primari durante i 60 secondi di preavviso. Anche gli altri clienti subiscono il blackout.

Prove aggiuntive da PowerShell

```powershell
& $godot --headless --path . -s res://tests/run_tests.gd -- --sites
& $godot --headless --path . -s res://tests/campaign.gd -- singola playtest
& $godot --headless --path . -s res://tests/campaign.gd -- singola espansiva
& $godot --path . res://tests/ui_states.tscn -- CARTELLA fase5
```

## Salvataggi e impostazioni

Lo schema 4 legge gli schemi 1–3. Conserva una copia separata prima di riprendere una partita con la nuova versione se vuoi tornare alla 0.4.0.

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


## Piccolo ISP · Scelta della macchina

In **Clienti → Bacheca**, scegli l’offerta e confronta le schede. Il bordo viola indica la selezione. Le schede rosa spiegano il blocco. Se ci sono più pagine, il numero sopra le schede cambia il gruppo di PC mostrato. Il riquadro giallo indica cosa resta sulla macchina e come varia il margine. Scorri fino a **Firma su…** per confermare. I pacchetti distribuiscono i servizi automaticamente. Per spostare un cliente apri **In corso** e, se hai più di due macchine, usa **Scegli destinazione** prima dello spostamento.
