# PROGRESS — Server Room

Ultimo aggiornamento: 13/12/2026 · Versione progetto 0.5.1 · Godot 4.7.2 stable (Mobile)

## 0.5.1 · Piccolo ISP

- Tema E per HUD e menu. Bacheca con una firma alla volta, schede illustrate ordinate per disponibilità, riepilogo dopo la firma e selezione diretta per i trasferimenti. Nessun cambio a salvataggi, economia o simulazione.
- Test automatici con copia privata, 8.617 verifiche e zero fallite. Clic a 1440×900 e 1024×600 per cambio offerta, scelta del PC 2 e firma. Rimane il precedente avviso ObjectDB. Dopo la suite è cambiata soltanto la cattura guidata in main.gd, ricontrollata con check_scripts (zero errori) ed export.
- Ispezione visiva della bacheca con otto macchine, anche al 140% a 1280×720. Corretto il contrasto della linguetta e lo spazio a sinistra. Per leggere le condizioni e firmare si scorre.
- Windows a 1440×900, 11 controlli della cattura superati dopo aver spostato la prova dello zoom su un punto libero della stanza. Finestra reattiva e chiusura normale con profilo isolato. Hash di partita e backup invariati.
- Da provare a mano la gestione di molti nodi e il trasferimento di clienti. Nessuna nuova misurazione su quattro semi per questa revisione grafica.

## Stato in breve

| Fase | Stato | Nota |
|---|---|---|
| 0 • Fondamenta | **Completata** | Progetto si importa e si apre senza errori; test di avvio headless |
| 1 • Simulazione della camera | **Completata** | Tutti i test numerici della sezione 3 e 8 passano; rollback e determinismo verificati |
| 2 • Demo Windows | **Completata e provata dal giocatore** | Entrambe le strade completabili, build Windows x86_64 esportata e provata |
| 3 • Economia dei clienti | **Completata e provata dal giocatore** (troppo lenta: corretta in fase 4) | Bacheca, reputazione, penali, rinnovi, picchi, consegne, scadenze, registro giornaliero |
| 4 • Dal garage alla sala server | **Provata dal giocatore** | Trasloco, calore, usura, componenti, rack, pacchetti, imprevisti |
| 5 • Gestione avanzata | **Build per il playtest** | Campagna completata dal simulatore, durata obiettivo ancora aperta |
| 6 e successive | Non iniziate | |

## Fase 5 • Verifiche del 13/12/2026

**Correzioni dal playtest.** Nodo calcolo a 6.000 cr, streaming, distribuzione e backup dalla sala. La dotazione di 250 Mbps resta disponibile. Le zone mostrano watt residui, soglie, temperatura prevista e anteprima di entrambe le destinazioni quando si sposta il raffreddamento.

**Progressione.** Datacenter da 24 posti e sei zone, personale, UPS, regole Eco, usura e qualità, ricerca in tre rami, repliche e critici. La sede regionale è rappresentata accanto al datacenter con 12 posti climatizzati dedicati ai nodi. Usa rete e alimentazione distinte. I dati dei clienti e il saldo sono comuni. Il finale misura tre critici per 600 secondi, incluso il blackout da 90 secondi. Dopo la vittoria si continua liberamente.

**Test automatici.** Godot 4.7.2, zero errori di compilazione e 8.594 verifiche riuscite con l’opzione aggiuntiva copia (due verifiche su una copia privata isolata). Test di salvataggi precedenti, esperienza termica, personale, carica, priorità, budget, ripristino Eco, ricerca, firma, quinto secondo di subentro, ricavo unico, corrente regionale, prova su copia e vittoria con migrazione. Clic simulati a 1440×900 e 1024×600 per ingresso nella gestione, tecnico, attivazione Eco e avvio della sfida. I restanti comandi avanzati sono verificati in simulazione o per ispezione, senza una copertura completa dei clic.

**Campagna prudente dalla vittoria in camera.** Tempi simulati a 1×. Il criterio soldi fermi misura il periodo consecutivo più lungo in cui il saldo copre gli articoli acquistabili senza acquisti utili. Un annuncio conta dopo una firma.

| Seme | Datacenter | Regionale | Vittoria | Soldi fermi | Reputazione finale |
|---|---:|---:|---:|---:|---:|
| 3 | 1:03:01 | 1:38:46 | 1:49:00 | 9:45 | 0 |
| 11 | 1:01:31 | 1:38:01 | 1:48:15 | 7:15 | 29 |
| 29 | 1:03:31 | 1:38:16 | 1:48:30 | 5:00 | 9 |
| 47 | 0:56:01 | 1:32:01 | 1:42:15 | 9:45 | 7 |

Sul seme 3 nei primi 80 minuti la pausa massima fra acquisti è 7 minuti e quella con soldi fermi 4:45. Le strategie espansiva e playtest sullo stesso seme vincono in 1:49:15 e 1:49:00. Il profilo playtest è una variante automatica, non una riproduzione delle azioni umane. Le 6–7 ore attive restano da raggiungere. I giocatori automatici concentrano la protezione sui tre critici, con molte penalità sugli altri clienti e saldi finali elevati. Da riequilibrare dopo il playtest. La versione 0.5.0 non include il recupero offline.

**Build e verifica visiva.** Esportazione Windows con profilo isolato e template locali. Cattura a 1440×900 con 11 verifiche OK, inclusi datacenter, gestione, seconda sede e ripresa. La cattura prepara requisiti di prova per la sede regionale. La campagna automatica li ottiene giocando. Esaminate 23 immagini della build e gli stati della fase 5 sul progetto anche a 1024×600 e al 140%. Corretto un riferimento al monitor liberato durante il passaggio al datacenter. Avvio normale con copia privata, finestra reattiva a 10 s e chiusura con codice 0. Hash SHA-256 di principale e backup identici prima e dopo la build. Nessuna pubblicazione. Mancano playtest umano della fase 5, ascolto e misure FPS.

## Storico delle versioni 0.1–0.4

## Cosa è giocabile adesso

La sequenza della sezione 2, dall'inizio alla vittoria:

1. Menu principale → *Nuova partita*. Tramonto in camera, vecchio tower spento sotto la scrivania, obiettivo «Accendi il PC sotto la scrivania».
2. Clic sul tower → *Accendi*: ventola, LED, monitor che fa il boot; potenza e rete aggiornate nella barra.
3. *Clienti*: Forum di quartiere e Radio indipendente; il Forum del circolo arriva con il secondo tower. Ogni carta mostra l'anteprima per host: CPU, RAM, banda, watt, margine. Firmare avvia l'orologio.
4. Guadagno fino a 120 cr → *Acquisti* → tower usato → modalità costruzione sullo slot libero (fantasma verde/rosso, conferma o annulla).
5. Il secondo tower acceso **normale** con la radio porta il consumo a 280 W su 260 W: prima della conferma compare la carta *Sovraccarico* con spiegazione e rimedi da spuntare (sostituire la radio, profilo Eco, potenziare la linea). Forzando, il contatore scatta: blackout, ventole che si fermano, carta *Blackout* con «Ripristina configurazione sicura».
6. Soluzioni osservabili: profilo Eco (60–100 W per macchina, CPU dimezzata) con due forum, sostituendo gratis la radio se serve; oppure linea da 450 W e rete da 25 Mbps per tenere insieme radio e forum. Spostare la radio sull'altro tower non basta.
7. Vittoria: due clienti attivi al 100% e margine positivo per 30 s consecutivi.

Inoltre: pausa/1×/3×, pannelli Bilancio (grafico ultimi 60 s, voci di costo) ed Eventi, insolvenza con ripartenza minima, menu di pausa, opzioni (volumi master/effetti/ventole, audio on/off, movimento ridotto, scala testo, qualità grafica, schermo intero), salvataggio automatico ogni 30 s, dopo scelte importanti, in uscita, in perdita di focus.

Nessun controllo è finto: i pulsanti che non possono agire sono disabilitati con il motivo (saldo, slot, RAM…) e non ci sono voci per funzioni future.

## Fase 3 • Economia dei clienti (12/12/2026)

La bacheca si apre dopo la vittoria in camera, così il tutorial resta identico. Le partite già vinte la trovano aperta al caricamento.

- **Bacheca**: tre offerte, una cambia ogni 120 s; un'offerta può essere tenuta da parte per un giorno. Solo offerte rispettabili nella sede con al massimo un acquisto. Le offerte iniziali restano sempre disponibili.
- **Contratti**: standard (1 giorno, 90%) e premium (2 giorni, 98%, +40%, da reputazione 25). Ogni giorno dalla firma si valuta la qualità media: +2 reputazione, oppure −3 e penale del 15%. Due giorni falliti di fila chiudono il contratto. Rinnovo solo se autorizzato. Recesso: un minuto di tariffa e 1 reputazione.
- **Picchi**: negozio ai saldi (dal minuto 3:20 per 90 s), radio al tramonto (dal minuto 7:00 per 60 s), con avviso 60 s prima. Un picco senza preavviso completo viene saltato.
- **Consegne**: il rendering paga una volta sola, 156 cr per 120 unità entro 240 s.
- **Interfaccia**: Clienti ha le viste In corso, Bacheca, Scadenze (linea temporale). Bilancio mostra entrate, costi e acquisti per giorno.

Scelte fatte dove la specifica lasciava spazio:

- I contratti **critici** sono nei dati ma non compaiono: richiedono una replica, che arriva in fase 5.
- Il contatore considera anche i picchi previsti: avvisa prima della firma. Se si prosegue, scatta al picco e la configurazione sicura regge anche il resto del picco.
- Penali e recessi non portano mai il saldo sotto zero: si paga fino al saldo disponibile.
- Un lavoro a consegna su un tower usato finisce all'ultimo secondo utile: serve un PC libero e senza interruzioni.
- Formato di salvataggio versione 2; le partite della versione 1 si caricano.

Misure con un giocatore automatico (due tower, 450 W, 25 Mbps, solo contratti, cinque semi casuali): 82–119 cr/min di media nella prima ora, 450 cr per il garage raggiungibili in circa 5 minuti dopo la vittoria. Con i 5:45 misurati dal giocatore la prima espansione cade a circa 11 minuti, dentro l'obiettivo di 10–20.

**Obiettivo di durata deciso dal giocatore**: almeno 6–7 ore di gioco attivo per arrivare al finale. Va verificato con i simulatori quando le fasi 4 e 5 esistono e tarato in fase 6.

## Fase 4 • Dal garage alla sala server (13/12/2026)

- **Sedi**: garage (450 cr) e sala server (2.500 cr, 5 clienti, reputazione 20). Il trasloco si conferma a tempo fermo e porta con sé macchine, clienti e saldo.
- **Macchine**: mini PC, rack da 12U, nodi standard, archivio e calcolo. RAM e dischi aggiuntivi, rivendita al 60%, cambio di posto, spostamento dei clienti senza interruzioni in 10 s.
- **Calore e usura**: zone con temperatura attuale e a regime, ventole e climatizzatori, CPU al 70% oltre 38 °C, arresto a 45 °C, manutenzione e riparazione.
- **Corrente**: fuori dalla camera lo scatto non ferma più il tempo. Protezione facoltativa con macchine essenziali. Quattro livelli di potenza e di rete.
- **Clienti**: pacchetti da 3, 5 e 10 servizi; commesse urgenti. Con più di 12 clienti le schede si aprono a gruppi, prima quelle in difficoltà.
- **Imprevisti** ogni due giorni, annunciati 60 s prima: ondata di calore, traffico, energia cara, commessa urgente.
- Salvataggi in versione 3; le versioni 1 e 2 si caricano. Provato su una copia della partita reale del giocatore (1.723 cr, giorno 4): garage subito, sala dopo circa 11 minuti.

### Differenze dalla specifica, per correggere il ritmo

| Voce | Specifica | Gioco | Motivo |
|---|---|---|---|
| Reputazione per giorno riuscito | +2 | +4 | Premium all'inizio del terzo giorno |
| Picco superato, consegna puntuale | 0 | +1, +2 | La reputazione segue ciò che fai |
| Usura al minuto | 0,08 + 0,12 × CPU + 0,5 | 0,25 + 0,35 × CPU + 1,5 | Con i valori originali la manutenzione non capitava mai |
| Nodo standard, archivio, calcolo | 850, 1.100, 2.200 | 1.200, 1.500, 12.000 | In pochi minuti si comprava tutto |
| Annuncio | assente | 25, 90, 600 cr per sede, raddoppia nello stesso giorno | Acquisto sempre utile: rinnova la Bacheca |

### Ritmo misurato

Giocatore automatico a 1×, dalla vittoria in camera: garage a 9 min, premium a 21 min, sala a 30 min, primo nodo a 39 min. Nei primi 80 minuti la pausa più lunga fra due acquisti è 7 min e quella con soldi fermi 4 min. `tests/test_pace.gd` fallisce se si superano 10 e 7 minuti.

Limite noto: nella seconda ora, su quattro semi casuali, i soldi fermi arrivano a 6–17 minuti. Dopo circa due ore la sala è quasi piena e il saldo cresce senza sbocco: serve il datacenter (fase 5). L'obiettivo di 6–7 ore **non è ancora raggiunto**.

## Verifiche — distinte per tipo

### Test automatici (eseguiti, risultato reale)

Comando: `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/run_tests.gd`
Risultato: **8416 verifiche, 0 fallite** (circa 6600 controllano una per una le offerte generate dalla bacheca; unico avviso: alcune istanze ObjectDB non liberate all'uscita headless, innocuo).

- `test_simulation.gd`: tutti i casi della tabella sezione 8 (86,80 cr / 160 W / 4 Mbps a 60 tick; 120 cr a 90 tick con radio; 280 W ed eccedenza 20 W con ripristino senza duplicare acquisti; forum + tower inattivo 240 W; due forum normali 280 W rilevati prima della conferma; due forum Eco 240 W, 100%, +28,60 cr in 30 tick; radio+forum a 10/14 poi 100% a 25 Mbps; saldo esattamente pari al prezzo; anteprima/pausa/annullamento senza effetti), rifiuto per RAM, sospendi/riprendi/chiudi, comandi non validi, insolvenza, determinismo (stessi comandi → stessa impronta di stato), reset della serie.
- `test_economy.gd`: soglia esatta (60 s di fermo passano, 61 no), penale, due fallimenti, rinnovo, recesso, picchi, pagamento unico del rendering, registro che spiega il saldo, ripresa identica dopo il salvataggio, partite della versione 1.
- `board_ui.gd`: bacheca, firma, rinnovo, scadenze e recesso con clic simulati a 1440×900 e 1024×600.
- `test_sites.gd`: trasloco, livelli, rack, calore, arresto, usura, protezione, imprevisti, pacchetti, annuncio, partite della versione 2.
- `test_pace.gd`: ritmo degli acquisti. `site_ui.gd`: trasloco, posto scelto nella stanza, componenti, riparazione, rack e pacchetti con clic simulati a 1440×900 e 1024×600; 105 clienti aperti in 114 ms.
- `test_save.gd`: 17 s salvati + 13 s alla ripresa = vittoria; principale corrotto → backup con messaggio; entrambi corrotti → conservati e messi da parte; versione futura non sovrascritta; stato di blackout sopravvive al riavvio; float e interi ricaricati bit per bit.
- `test_balance.gd` (simulatore headless, strategie riproducibili):
  - `forum_eco`: 120 cr a 135 s, vittoria a 166 s, 0 scatti
  - `radio_swap`: 120 cr a 90 s, vittoria a 121 s, 0 scatti
  - `radio_upgrades`: vittoria a 309 s con linea 450 W e rete 25 Mbps
- `test_loc.gd`: ogni chiave usata nel codice esiste in `it.json`.
- Avvio della scena principale (`smoke_test`) dentro il runner.
- `check_scripts.gd`: 0 script con errori. `--import`: exit 0.

### Verifica visiva (eseguita sul gioco reale, finestra vera)

- Cattura scriptata `-- --capture=docs/screenshots`: 9 schermate in `docs/screenshots/` (menu, tramonto, offerte, tower acceso, costruzione, sovraccarico, blackout, bilancio, vittoria) a 1440×900, senza errori di script.
- Stesse 9 schermate a 1280×720, 1920×1080 e 1560×720 (≈19,5:9) in `docs/screenshots/risoluzioni/`: nessun testo tagliato o pannello fuori schermo.
- Clic del mouse simulato sul tower durante la cattura → pannello del tower aperto («verifica clic sul tower: OK»).

### Correzioni dal playtest (12/12/2026)

- Segnalato: Opzioni → grafica Efficienza → *Indietro* non tornava al menu e il riquadro si spostava. Causa: il menu si ricostruiva e registrava sé stesso come provenienza. Corretto, anche per Esc e per il menu di pausa.
- Trovati nella stessa area e corretti: *Indietro* dopo la scala del testo chiudeva tutto; *Indietro* fuori schermo con testo al 140%; clic perso dopo la scala da tastiera.
- Segnalato: scorrendo un pannello col trackpad zoomava anche la stanza. Causa: Godot fa passare rotella e gesti attraverso i riquadri. Ora sopra l'interfaccia la camera li ignora (`Hud.covers`) e lo zoom è proporzionale al movimento del trackpad. Regressione: `tests/panel_input.gd`. Confermato dal giocatore con un trackpad vero.
- Regressione: `tests/menu_flow.gd`, clic, frecce e trascinamento simulati a 1440×900, 1280×720, 1024×600, 1920×1080. Anche la cattura scriptata prova *Indietro*; eseguita sulla build riesportata: OK.

### Build Windows 0.4.0 (eseguita il 13/12/2026)

- Export exit 0. Partita scriptata nella build fino alla sala server: otto controlli con clic reali OK (menu, tower, rotella, firma, trasloco in garage, ventola nella stanza, trasloco in sala, salvataggio), exit 0, nessun errore. Ripetuta a 1280×720, 1560×720 e 1920×1080.
- Il salvataggio del giocatore è identico prima e dopo le prove.

### Build Windows precedente (eseguita il 12/12/2026)

- Template ufficiali da GitHub `godotengine/godot`, SHA-512 e SHA-256 corrispondenti a quelli pubblicati.
- `--export-release "Windows Desktop"`: exit 0, `build/windows/ServerRoom.exe` (109 MB) + `ServerRoom.pck` (0,5 MB).
- Copia in una cartella esterna con spazi e accenti: partita scriptata fino alla vittoria, 10 schermate, clic sul tower, rotella e *Indietro* OK, nessun errore nel log, exit 0. Ripetuta con la nuova interfaccia.
- Nuova interfaccia, avvio normale: processo attivo dopo 10 s, poi terminato dal test.
- Build precedente, avvio normale: finestra «Server Room» reattiva dopo 10 s, circa 584 MB di RAM; chiusura della finestra pulita, exit 0.
- Non provata con questa build: ripresa di una partita reale dopo la chiusura (coperta dai test automatici sul progetto).

### Ispezione del codice

- Comandi validati su copia dello stato; nessuna mutazione durante anteprime.
- Nessun asset esterno a parte due caratteri OFL: il resto è generato in `world/mesh_factory.gd`, `world/materials.gd`, shader in `world/shaders/`, icone vettoriali in `ui/v_icon.gd`, suoni in `services/audio_service.gd`.

### Bloccate / non eseguite

- **Altri PC**: la build è stata provata solo su questa macchina (RTX 3050 Laptop). L'eseguibile non è firmato: altrove SmartScreen può mostrare un avviso.
- **FPS** non misurati.
- **Playtest manuale umano**: non eseguito da una persona. Checklist qui sotto da compilare.
- Audio verificato solo come generazione senza errori, non ascoltato.

## Checklist manuale per il playtest (da compilare)

| # | Passo | Atteso | Esito |
|---|---|---|---|
| 1 | Avvio dall'editor (F5) | Menu su tramonto, nessun errore in Output | |
| 2 | Nuova partita, clic sul tower, Accendi | LED, ventola udibile, monitor in boot, 120 W | |
| 3 | Clienti → Forum | Orologio parte, saldo sale, margine positivo | |
| 4 | Esc → Esci, riapri → Continua | Stesso saldo e stesso tick | |
| 5 | Acquista tower, piazzalo | Fantasma, conferma, secondo tower sulla scrivania | |
| 6 | Accendi il secondo tower (normale, con radio) | Carta Sovraccarico prima dello scatto | |
| 7 | Forza → blackout → Ripristina | Luci tornano, nessun acquisto duplicato | |
| 8 | Sostituisci la radio con il forum, tower in Eco, secondo forum | Due clienti al 100%, serie 30 s, vittoria | |
| 9 | Opzioni: scala testo, schermo intero, volumi | Effetto immediato, persistono al riavvio | |
| 10 | Finestra ridimensionata / 1280×720 | HUD leggibile, nulla fuori schermo | |

## File importanti

- `main.gd` / `main.tscn` — controller: input, comandi, salvataggi, cattura.
- `sim/game_state.gd`, `sim/simulation.gd`, `sim/content.gd` — stato unico, tick fissi da 1 s, comandi, anteprime, sovraccarico, obiettivi.
- `services/save_service.gd` — salvataggio con file temporaneo, verifica, backup, blocco versioni future.
- `services/loc.gd`, `data/locale/it.json` — localizzazione e formati numerici italiani.
- `world/room_view_3d.gd`, `world/tower_view.gd`, `world/monitor_view.gd`, `world/camera_rig.gd`, `world/lighting_controller.gd` — diorama.
- `ui/hud.gd` + `ui/ui_theme.gd`, `ui/v_icon.gd`, `ui/meter_bar.gd`, `ui/line_chart.gd`, `ui/ledger_row.gd`, `ui/sign_line.gd` — interfaccia.
- `data/demo.json` — tutti i numeri della demo.
- `tests/` — runner, test, simulatore di bilanciamento, anteprima visiva (`visual_preview.tscn`).

## Decisioni

- **Test numerici prima di tutto**: dove la specifica era ambigua ho seguito la tabella della sezione 8 (consumo `base + 80 × min(1, cpu/4, limite)`, controllo sovraccarico strettamente `> limite`, canone 2 cr/min solo dopo la prima firma, qualità = min(CPU, rete)).
- **Prima firma = avvio dell'orologio** (velocità 1×), così il giocatore non perde denaro mentre esplora.
- **Localizzazione propria** (`Loc` + JSON) invece del CSV di Godot: chiavi verificabili da test e formati italiani (1.234,56 cr).
- **Codec esatto nei salvataggi**: i float sono salvati come bit esadecimali, perché il JSON perdeva cifre e rompeva la ripresa dallo stesso tick.
- **Schermo del monitor UNSHADED** con texture della SubViewport: con `emission_texture` risultava bianco.
- **HUD scalato dal tema**, non dal canvas: testo nitido a ogni DPI; scala = min(L/1440, A/900) limitata 0,85–2 × scala testo.
- **Cattura in un salvataggio separato** (`user://capture/`) per non toccare la partita del giocatore.
- `tests/` e `docs/` esclusi dall'export; `build/` e `tools/` esclusi dalla scansione con `.gdignore`.

## Limiti noti

- Build non firmata e provata su un solo PC.
- Un solo slot di salvataggio (come da specifica per la demo); solo italiano.
- Sistemi della fase 5 (personale, UPS, automazione, datacenter, ricerca, repliche) e progressi offline intenzionalmente assenti.

## Prossimo passo previsto alla fine della fase 4

1. Playtest della fase 4 dalla partita esistente: il ritmo regge anche a 3×?
2. **Fase 5**, partendo dal formato di salvataggio 3: datacenter, personale, automazione, UPS, repliche.

## Interfaccia «Contratto» (scelta dal giocatore il 12/12/2026)

- Applicata a tutto il gioco, menu e opzioni compresi: estratto conto in alto a sinistra, orologio in alto a destra, linguette in basso, promemoria, fogli a destra.
- I contratti si firmano con un clic sulla riga della firma. Con due tower si sceglie prima il PC.
- L'avviso del contatore propone fino a tre rimedi; ognuno viene applicato davvero e accende il PC entro il limite. Se il saldo non basta, il rimedio è disabilitato.
- La camera allarga l'inquadratura quando un foglio copre la stanza.
- Caratteri: Work Sans e Nothing You Could Do, licenza OFL, in `ui/fonts/`. Le licenze sono anche in `build/windows/licenze/`.
- `tests/contract_ui.gd`: firma, rimedi, avvisi e ingombri a 1440×900 e 1024×600, con clic simulati.
- `tests/ui_states.tscn` fotografa 17 stati, anche a 1024×600 e con testo al 140%: `Godot --path . res://tests/ui_states.tscn -- CARTELLA`.
- Le quattro proposte restano in `docs/ui-preview/`.
