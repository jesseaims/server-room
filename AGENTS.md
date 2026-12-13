# Server Room: passaggio di consegne

Aggiornato il 13/12/2026, versione 0.5.1. Scritto per l'agente che prosegue il lavoro (Codex).

Gestionale 3D in Godot: da un vecchio PC in camera da letto si arriva a una rete di sedi. Fase 5 disponibile nel ramo locale fase-5. **Attendere il playtest e l’autorizzazione prima della fase 6.**

## 1. Da leggere prima di toccare il codice

1. Questo file: stato, regole, fasi mancanti, controlli.
2. [SERVER_ROOM.md](SERVER_ROOM.md): la specifica completa. Per la fase 5 servono i §5, 6 e 7.
3. [PROGRESS.md](PROGRESS.md): cosa è stato provato e le differenze volute dalla specifica.
4. [README.md](README.md): comandi e struttura delle cartelle.

In caso di conflitto valgono, nell'ordine: le richieste del giocatore, i valori in `data/demo.json` con i test, la tabella «Differenze dalla specifica» in PROGRESS.md, la specifica. Non riportare prezzi, usura e reputazione ai valori originali: sono stati cambiati apposta.

## 2. Regole date dal giocatore

- Rispondi in italiano. Anche testi del gioco, commenti e documenti sono in italiano.
- «Nessun pulsante finto»: ogni comando visibile funziona, oppure è disabilitato con il motivo. Niente voci per funzioni future.
- «Non dichiarare una build funzionante senza averla provata. Non pubblicare nulla e non acquistare asset.»
- Conserva il lavoro esistente compatibile. Correggi i test a ogni fase e aggiorna PROGRESS.md.
- Non scaricare file o programmi senza chiedere prima.
- Fai **una fase alla volta** e fermati per il playtest. Il giocatore ha autorizzato fino alla fase 5.
- **Il ritmo conta più delle funzioni.** Il giocatore ha trovato la fase 3 «molto noiosa» a 3×: soldi fermi e niente da comprare. Vuole almeno 6–7 ore di gioco attivo, riempite da decisioni e non da attese.
- Stile scelto dal giocatore per la 0.5.1 «Piccolo ISP» (E). Pannelli crema e lilla, schede illustrate, riepilogo giallo e pulsante di firma con destinazione. Conservare le licenze di Outfit e National Park.

## 3. Sicurezza dei dati

- Il salvataggio del giocatore è `%APPDATA%\Godot\app_userdata\Server Room\save.json` (più `save.bak.json`). **Non modificarlo mai.** Prima di avviare la build, calcola l'hash e fanne una copia; alla fine controlla che l'hash sia uguale.
- Prima di esportare, controlla che `ServerRoom.exe` non sia aperto. Se lo è, chiedi al giocatore di chiuderlo: non terminare i suoi processi.
- Il progetto è su GitHub, ramo `main`, **pubblico**: non caricare mai salvataggi, percorsi personali, email, chiavi o password. Lavora su un ramo per fase e carica solo se il giocatore lo chiede. `build/` e `tools/` restano fuori dal repository, quindi su un altro PC vanno ricreati. I commit di questa cartella usano l'indirizzo anonimo di GitHub: non cambiarlo.

## 4. Comandi (PowerShell, dalla cartella del progetto)

```powershell
$godot = "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe"
```

| Scopo | Comando |
|---|---|
| Importare (dopo nuovi file) | `& $godot --headless --path . --import` |
| Compilazione degli script | `& $godot --headless --path . -s res://tests/check_scripts.gd` |
| Tutti i test (pochi minuti) | `& $godot --headless --path . -s res://tests/run_tests.gd` |
| Ritmo: fino al finale, 4 semi | `& $godot --headless --path . -s res://tests/campaign.gd` |
| Ritmo: un seme, elenco acquisti | aggiungi `-- --log` |
| Provare prezzi senza cambiare i dati | aggiungi `-- --log node_compute=9000 rack=600` |
| Tempi della simulazione | `& $godot --headless --path . -s res://tests/perf.gd` |
| Foto di tutti gli stati | `& $godot --path . res://tests/ui_states.tscn -- C:/percorso/cartella` |
| Esportare | `& $godot --headless --path . --export-release "Windows Desktop" build/windows/ServerRoom.exe` |
| Provare la build | `build\windows\ServerRoom.exe --resolution 1440x900 -- --capture=C:/percorso/cartella` |

La cattura gioca una partita guidata con clic simulati, usa un salvataggio separato (`user://capture/`) e stampa righe «verifica …: OK» o «FALLITO». La cartella indicata deve esistere.

Ambiente: Godot 4.7.2 stable, renderer Mobile, Windows 11. I template di export sono già installati. Non aggiornare Godot senza chiedere.

## 5. Com'è fatto

| File | Ruolo |
|---|---|
| `data/demo.json` | Tutti i numeri: sedi, macchine, servizi, bacheca, calore, usura, imprevisti |
| `data/locale/it.json` | Tutti i testi |
| `sim/game_state.gd` | Stato unico della partita, salvataggio (`SCHEMA_VERSION` 4), caricamento delle versioni vecchie |
| `sim/simulation.gd` | Tick da 1 s, comandi, anteprime, contratti, calore, acquisti |
| `sim/site_rules.gd` | Posti, zone, unità nei rack |
| `sim/content.gd` | Carica e controlla `demo.json` |
| `main.gd` | Input, comandi, posizionamento, salvataggi, cattura |
| `ui/hud.gd`, `ui/site_panels.gd` | Interfaccia; nel secondo zone, rack, manutenzione, trasloco |
| `world/room_view_3d.gd`, `world/site_shells.gd` | Stanza 3D; garage e sala |
| `tests/campaign_sim.gd` | Giocatore automatico che misura il ritmo |

Regole tecniche da conoscere:

- La UI manda comandi con `sim.execute({...})`. I tipi in `CONFIG_COMMANDS` agiscono su una copia e poi sostituiscono lo stato: **dopo un comando rileggi host e contratti**, i vecchi dizionari non sono più validi.
- `preview` e `forecast` lavorano su copie e non cambiano né saldo né sequenza casuale.
- La simulazione non usa nodi, orologio o input. Stessi comandi, stesso stato. Il caso viene solo da `rng_seed` e `rng_state`.
- Un nuovo campo dello stato va in `to_dict`, `apply_dict` con valore predefinito, e nel test delle partite vecchie. Le versioni 1, 2 e 3 devono continuare a caricarsi.
- I float sono salvati in forma codificata: per leggere un salvataggio usa `SaveService.load_game()`, non `JSON.parse_string` da solo. Restituisce un dizionario da passare a `GameState.apply_dict`.
- Le macchine si creano con `GameState.new_host(...)`. Il posto a pavimento è il campo `slot`, quello di un rack è `cell`.
- Fuori dalla camera uno scatto del contatore **non ferma il tempo**. In camera sì.
- I pacchetti sono più contratti con lo stesso `group`: per contare i clienti usa `sim.clients()`, non `state.contracts.size()`.
- Il foglio aperto si ricostruisce solo se cambia `_signature()`. I valori che cambiano ogni secondo vanno nelle funzioni `_live`; un nuovo campo che cambia i pulsanti va nella firma.
- Testi: `Loc.t("chiave")`. Le chiavi dinamiche si scrivono `Loc.t("prefisso.%s" % x)`. `test_loc.gd` segnala errori ed eventi senza testo.
- GDScript è tipizzato: un tipo `Variant` dedotto è un errore.
- Negli script di prova lanciati con `-s`, un errore prima di `quit()` lascia Godot aperto all'infinito: metti il lavoro in una funzione separata e chiama `quit()` dopo. Imposta sempre un timeout.

## 6. Stato delle fasi

| Fase | Stato |
|---|---|
| 0 Fondamenta, 1 Simulazione, 2 Demo Windows | Fatte, provate dal giocatore |
| 3 Economia dei clienti | Fatta, provata: era troppo lenta, corretta nella 4 |
| 4 Dal garage alla sala server | Provata dal giocatore, riscontro recepito nella fase 5 |
| 5 Gestione avanzata e finale | Build 0.5.1 provata, in attesa del playtest |
| 6 Idle e bilanciamento | Da fare |
| 7 Edizione Windows | Da fare |
| 8 Adattamento touch | Da fare |
| 9 iOS su dispositivo | Da fare, richiede un Mac |

Verifica della 0.5.0 del 13/12/2026 documentata in PROGRESS.md. 8.594 verifiche incluse due su copia privata, zero fallite. Export e cattura Windows, avvio normale isolato, hash invariati. I dati avanzati sono in GameState.ops. Gli host regionali usano remote e posti da 24 a 35. Il campo standby dei contratti punta alla riserva. Il laboratorio e la gestione sono in ui/site_panels.gd.

**Prima della fase 6** raccogli il riscontro su calore, redditività del nodo, contratti di rete, ricerca, preavviso e qualità dei clienti esclusi dal finale. Durata simulata 102–109 minuti dalla fine della camera e fino a 9:45 con soldi fermi. Non è raggiunto il traguardo delle 6–7 ore. Mancano FPS, ascolto e prova su altri PC.

### Storico della versione 0.4.0

Verifica precedente (13/12/2026): 8.416 verifiche, 0 fallite. Build 0.4.0 esportata e provata a 1440×900, 1280×720, 1560×720 e 1920×1080, senza errori. Una copia della partita del giocatore (giorno 4, 1.723 cr) si carica e arriva in sala.

### Problemi aperti

1. **Seconda ora con soldi fermi.** Con il giocatore automatico, su quattro semi, si resta da 6 a 17 minuti con soldi e niente di utile da comprare. Dopo circa due ore la sala è quasi piena e il saldo cresce senza sbocco.
2. **L'obiettivo di 6–7 ore non è raggiunto.** Oggi ci sono circa due ore di contenuti.
3. Il giocatore automatico arriva a circa 100 contratti: verificare se per una persona è troppo da gestire.
4. FPS mai misurati, audio mai ascoltato, build provata su un solo PC, eseguibile non firmato.

## 7. Specifiche di riferimento delle fasi 5–9

### Prima di iniziare la fase 5

- Chiedi al giocatore com'è andata la fase 4: ci sono attese a 3×? In quale sede? Il calore si capisce?
- Correggi ciò che segnala prima di aggiungere sistemi.

### Fase 5: gestione avanzata e finale

Ordine consigliato, perché ogni passo sblocca il successivo:

1. **Datacenter.** 12.000 cr, 3 rack occupati, reputazione 45. Dà 24 posti, 25 kW, 1 Gbps, affitto 180 cr/min. È lo sbocco per i soldi fermi, quindi viene per primo. I requisiti usano già `goal_racks` e `goal_reputation` in `demo.json` e `next_goal()`. Servono anche la stanza 3D e le zone.
2. **Personale**, dalla sala server. Tecnico a 6 cr/min (manutenzioni autorizzate, in coda) e operatore a 9 cr/min (spostamenti automatici). Coda, costo previsto e licenziamento gratuito. Alleggerisce la gestione manuale di molti clienti.
3. **UPS.** 600 cr, protegge fino a 1.000 W per 30 s, si ricarica in 120 s. Non aumenta la portata del contatore.
4. **Regole automatiche.** Condizione, soglia, azione, priorità, limite di spesa. Massimo una modifica per macchina ogni 30 s; ripristino sotto il 75% per 15 s. Mai oltre il budget, mai firmare clienti da sole. Registro delle decisioni.
5. **Ricerca**, dal datacenter. 600 CPU-secondi per un punto. Tre rami (Efficienza, Continuità, Operazioni), costi 3 e 8.
6. **Repliche e contratti critici.** La replica locale nasce dal ramo Continuità: riserva tutta la RAM e il disco, usa il 10% di CPU e rete, subentra dopo 5 s. I critici (99,5%, reputazione 60, tariffa ×2) sono già in `demo.json` ma nascosti da `requires_replica` in `tier_unlocked()`.
7. **Rete regionale.** 35.000 cr e 2 contratti critici conclusi. Seconda sede gestita insieme alla prima: oggi lo stato ha **una sola sede attiva** (`state.site`), quindi serve un cambio di struttura e di versione del salvataggio. È la parte più rischiosa: progettala prima di scrivere codice.
8. **Finale.** Blackout programmato di 90 s della sede principale con tre clienti critici al 99,5% per un giorno. Prova simulata prima di iniziare. Poi modalità libera.

I prezzi di datacenter e rete regionale sono quelli della specifica. Il giocatore automatico supera i 3.000 cr/min in sala, quindi 12.000 cr arrivano in circa 4 minuti: quasi certamente vanno alzati. Decidi con `campaign.gd`.

Controlli per chiudere la fase:

- [ ] Priorità delle regole rispettate e nessuna oscillazione (Eco acceso e spento di continuo)
- [ ] Limiti di spesa mai superati
- [ ] Passaggio alla replica dopo 5 s, un solo flusso di ricavo, nessun dato duplicato
- [ ] Impossibile firmare un critico senza replica valida
- [ ] Nessuna ricerca richiede un contratto che essa stessa sblocca
- [ ] Vittoria raggiungibile spostando i servizi durante il preavviso
- [ ] Il giocatore automatico completa una campagna intera; annotati durata e punti morti
- [ ] `tests/test_pace.gd` esteso oltre gli 80 minuti attuali, con le nuove sedi
- [ ] Partite delle versioni 1, 2 e 3 ancora caricabili

### Fase 6: idle e bilanciamento

- Progressi offline da 0 a 8 ore reali, sempre a 1×, con gli stessi tick, a blocchi. Niente progressi se la partita era in pausa, niente nuovi imprevisti durante l'assenza.
- Il recupero si ferma al primo intervento obbligatorio. Il resoconto mostra tempo, entrate, costi, guasti e motivo della fermata.
- Stato e orario si salvano insieme prima del resoconto: lo stesso periodo non va mai contato due volte.
- Bilanciamento finale sulle 6–7 ore di gioco attivo.

Controlli:

- [ ] 3.600 tick online e offline danno lo stesso risultato, senza imprevisti
- [ ] Orologio arretrato, 8 ore, 72 ore, partita in pausa, due riaperture consecutive
- [ ] Tempo di recupero misurato con 100 macchine
- [ ] Eco non è sempre la scelta migliore
- [ ] Prima espansione in 10–20 minuti a 1×
- [ ] Campagna completa di almeno 6–7 ore, misurata e poi confermata dal giocatore

### Fase 7: edizione Windows

Tre salvataggi con conferma di sovrascrittura, traduzione inglese, tutorial ripetibile, statistiche finali, accessibilità, audio completo, icona, pacchetto Windows x86_64, licenze e note di rilascio. Nessuna pubblicazione.

Controlli:

- [ ] Installazione pulita e percorso con spazi e accenti
- [ ] DPI diversi, finestra ridimensionata, testo al 140%
- [ ] Salvataggi di tutte le versioni precedenti
- [ ] Nessuna stringa italiana rimasta in inglese e viceversa
- [ ] FPS misurati (obiettivo 60 a 1080p), con l'hardware dichiarato
- [ ] Audio ascoltato da una persona
- [ ] Licenze dei caratteri incluse (`build/windows/licenze/`)

### Fase 8: adattamento touch

Stesso progetto, layout orizzontale per iPhone e iPad, aree sicure, bersagli da almeno 44×44 punti, zoom a due dita, opzione 30 FPS.

Controlli:

- [ ] Tutorial completabile con un solo puntatore, senza tastiera né hover
- [ ] Nessuna parte irraggiungibile a 4:3 e 19,5:9
- [ ] Salvataggio alla perdita di attività

### Fase 9: iOS su dispositivo

Richiede un Mac con Xcode, i template di Godot e i dati dell'account sviluppatore, forniti dal proprietario e mai salvati nel progetto. TestFlight e App Store solo con un'autorizzazione separata.

Controlli:

- [ ] iPhone e iPad reali: schermo bloccato, interruzione audio, chiusura in background, riapertura
- [ ] Prestazioni e consumo prolungati (obiettivo 30 FPS)
- [ ] Stesso stato di prova, stessi risultati economici di Windows

## 8. Controlli a ogni fase

1. [ ] `check_scripts.gd`: 0 errori.
2. [ ] `run_tests.gd`: 0 fallite. L'avviso sulle istanze ObjectDB all'uscita è noto e innocuo.
3. [ ] `campaign.gd`: nessun nuovo tratto lungo con soldi e niente da comprare.
4. [ ] Nuovi comandi, errori ed eventi coperti da test e testi in `it.json`.
5. [ ] Nuovi flussi provati con clic simulati, sul modello di `tests/site_ui.gd`, a 1440×900 e 1024×600.
6. [ ] Nuovi stati aggiunti a `tests/ui_states.gd` e foto **guardate**, anche con testo al 140%.
7. [ ] Nuovi passaggi aggiunti a `_run_capture()` in `main.gd`.
8. [ ] Versione aggiornata in `project.godot`, build esportata, cattura senza «FALLITO».
9. [ ] Avvio normale della build: finestra reattiva, chiusura pulita.
10. [ ] Hash del salvataggio del giocatore identico prima e dopo; caricamento provato su una copia.
11. [ ] PROGRESS.md, README.md e questo file aggiornati, distinguendo test automatici, ispezione del codice e verifica visiva.
12. [ ] Resoconto al giocatore: cosa è cambiato, cosa non è stato provato, cosa deve provare lui.

## 9. Playtest attuale della fase 5

- [ ] Ripresa, nodo da 6.000 cr, rack occupati e spostamento del raffreddamento.
- [ ] Tre contratti di rete, personale, UPS e budget delle regole.
- [ ] Trasloco, ricerca, replica, critici e apertura regionale.
- [ ] Prova su copia, migrazione preventiva e vittoria.
- [ ] Durata reale a 3×, pause e qualità dei clienti rimasti nel datacenter.

### Checklist storica della fase 4

- [ ] *Continua* dalla partita esistente e trasloco in garage
- [ ] Posizionare una macchina e una ventola cliccando nella stanza
- [ ] Surriscaldare una zona e risolvere senza ricominciare
- [ ] Riparare una macchina, montare RAM, vendere un tower
- [ ] Trasloco in sala, primo rack, primo nodo, primo pacchetto
- [ ] Giocare un'ora a 3× e annotare quando ci si annoia e in quale sede
- [ ] Ascoltare i suoni
