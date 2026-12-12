# SERVER ROOM
## Specifica di gioco e piano di sviluppo per Claude Code

Titolo di lavoro. Gestionale 3D per giocatore singolo, con automazione e progressione idle. Prima Windows x86_64, poi iPhone e iPad. Funziona offline. Nessun account, valuta premium, pubblicità o servizio remoto. Tutti i clienti, dati e computer sono simulati. Il gioco non deve modificare il sistema operativo.

## 1. La promessa

È notte. In camera tua un vecchio tower fa rumore sotto la scrivania. Qualcuno vuole pagarti per tenere online il suo forum. Un'ora dopo hai trasformato il garage in una sala macchine e stai decidendo se accettare il picco di traffico di un festival. A fine campagna gestisci più sedi e devi far sopravvivere un servizio a un'interruzione regionale.

Il piacere centrale è osservare una stanza che si trasforma per effetto delle proprie decisioni. Ogni macchina acquistata compare fisicamente, ogni carico cambia luci e ventole, ogni problema ha un indizio nella stanza e una causa numerica consultabile. Il giocatore deve poter spiegare il prossimo investimento con una frase concreta, per esempio «ho CPU libera ma la linea è satura».

Tre ritmi convivono.
- In pochi secondi accendi, assegni, sposti, leggi la conseguenza.
- In una sessione di 10–20 minuti risolvi un collo di bottiglia, finanzi un'espansione e imposti una regola.
- Tra sessioni le scelte già fatte producono risultati. Al ritorno trovi un breve resoconto e una nuova decisione.

Nessun guadagno premendo ripetutamente un pulsante. Evita attese senza alternative. Durante l'attesa si può confrontare hardware, pianificare una disposizione futura, leggere un'offerta o simulare un acquisto senza spendere.

## 2. La prima partita, vincolante per la fase 2

1. Dal menu Nuova partita entra in una camera al tramonto. Ci sono una scrivania, un tower spento, un modem, una presa e una seconda postazione vuota. Saldo 60 cr. Tempo fermo fino al primo contratto. Una nota dice «Accendi il PC sotto la scrivania». Il PC è selezionabile anche dalla lista Dispositivi.
2. Accendendolo, il LED si illumina e il misuratore passa da 40 a 120 W. Arrivano due offerte. Il forum paga meno e lascia risorse libere. La radio paga meglio ma impegna tutta la linea. Mostra il margine previsto dopo le spese. Dopo la firma assegna il cliente al PC, avvia il tempo e mostra il primo accredito entro un secondo.
3. Il primo obiettivo è raggiungere 120 cr. Mostra il tempo previsto alla cifra al ritmo attuale. Le due offerte restano disponibili finché non vengono accettate. In questa fase i contratti sono a tempo indeterminato, senza multe, liberamente sospendibili e riattivabili.
4. Acquista il secondo tower per 120 cr. Viene installato spento. Ora puoi prevedere l'assorbimento all'accensione. Se hai scelto la radio, con il primo PC a pieno carico e il secondo inattivo arriveresti a 280 W contro 260 disponibili. Mostra «Supererai il limite di 20 W» e i comandi Annulla e Prova comunque.
5. Se confermato, fai scattare il contatore, spegni i tower e metti in pausa. Nessun danno. Mostra l'ultima lettura, evidenzia la presa e offri Ripristina configurazione sicura. Ripristina gratuitamente lo stato precedente all'azione, lasciando il secondo PC acquistato ma spento. Il giocatore prudente può evitare del tutto il guasto.
6. Due soluzioni. Limita entrambi i tower al 50% di CPU e servi due forum a piena qualità, oppure compra per 75 cr una linea elettrica da 450 W. Se hai scelto la radio puoi sostituirla gratis con il forum. Dopo l'acquisto del tower compare un secondo forum identico. Un upgrade di rete da 10 a 25 Mbps costa 60 cr e permette di ospitare radio e forum insieme.
7. Con due clienti al 100% per 30 secondi consecutivi accendi l'insegna della tua attività. Mostra bilancio, miglior margine, tempo di attività e il messaggio «La camera è diventata una sala server». Consenti di continuare o tornare al menu. Il garage diventa giocabile solo in fase 4.

La dimostrazione deve essere completabile senza provocare blackout e senza acquistare upgrade obbligatori. Prevedi un suggerimento contestuale dopo 20 secondi di margine nullo. Non coprire lo schermo con un tutorial a finestre successive.

## 3. Modello numerico iniziale

Valori di partenza modificabili da file dati. Usa crediti fittizi e secondi simulati. Un giorno dura 600 secondi. Il tempo dei primi obiettivi si misura a velocità 1×. Pausa, 1× e 3× disponibili. Pausa automatica durante le conferme critiche. Al ritorno da un menu ripristina la velocità precedente.

| Elemento | CPU | RAM GB | Disco GB | Rete Mbps | Ricavo cr/min |
|---|---:|---:|---:|---:|---:|
| Tower usato | 4 | 8 | 100 | condivisa | — |
| Forum di quartiere | 2 | 4 | 30 | 4 | 32 |
| Radio indipendente | 4 | 4 | 20 | 10 | 46 |
| Archivio fotografico, fase 3 | 1 | 2 | 80 | 3 | 26 |
| Negozio online, fase 3 | 3 | 6 | 40 | 6 | 45 |
| Rendering, fase 3 | 8 | 8 | 30 | 2 | 78 |

- Un servizio ha un host primario. RAM e disco sono riservati integralmente. Rifiuta con spiegazione una collocazione che li eccede. Un contratto sospeso conserva il disco, libera RAM e non genera entrate. La chiusura confermata libera anche il disco. Le offerte tutorial tornano sempre disponibili, con un massimo di due forum e una radio.
- La CPU è condivisa. Capacità effettiva = CPU nominale × limite scelto × fattore termico. Per ogni host calcola fCPU = min(1, capacità / somma richieste attive). Per ogni sede calcola fRete = min(1, banda / somma richieste attive). Un denominatore nullo dà 1. Qualità di un servizio attivo = min(fCPU, fRete). Se manca alimentazione o l'host è spento, qualità zero. Mostra quale vincolo è attivo. Nella demo fattore termico sempre 1.
- Potenza del tower acceso = 80 + 80 × min(1, CPU richiesta / 4, limite scelto × fattore termico) W. Spento = 0 W. Servizi di base della camera = 40 W. Nessun addebito prima della prima firma. Limite elettrico applicato alla somma, scatto solo se strettamente superiore. Controlla ogni cambio di stato, incluse riattivazioni e assegnazioni.
- Ricavo al minuto = somma dei compensi × rispettive qualità, calcolando ogni prodotto separatamente. Energia al minuto = watt totali × 0,02 cr. Canone di rete = 2 cr/min, invariato nel tutorial. Margine = ricavo meno energia, canoni e, dalle fasi successive, affitti, personale e penali. Ogni secondo accredita 1/60 del margine. Conserva frazioni di credito con accumulatore, arrotonda solo nell'interfaccia. Mai basare la simulazione sulle stringhe visualizzate.
- Valori di controllo. Un forum su un tower assorbe 160 W totali e rende 26,8 cr/min netti. Radio da sola 200 W e 40 cr/min netti. Da 60 cr raggiungi 120 dopo 135 o 90 tick rispettivamente. Due forum su due tower in Eco consumano 40 + 2 × (60 + 40) = 240 W, margine 57,2 cr/min. Mostra questo beneficio nella scheda prima della selezione.
- Nella demo offri solo i profili Normale e Eco. In Eco il limite è 0,5 e la base è 60 W. Sostituisci 80 con 60 solo nel termine fisso della formula di potenza. Un tower normale con forum e un secondo normale inattivo richiedono 240 W, quindi l'accensione riesce. Assegnare il secondo forum porta a 280 W. Con la radio il sovraccarico avviene già all'accensione. Adegua il suggerimento alla situazione effettiva.
- Prevenzione dei blocchi. Il primo tower è invendibile, la modalità Eco è gratuita e il primo forum è sempre recuperabile. A saldo zero e margine negativo interrompi gli addebiti, metti in pausa e offri Riavvio minimo. Spegni gli extra, archivia senza penale i contratti incompatibili e avvia il forum sul primo PC in Eco. Mostra un riepilogo prima di procedere. Non regalare oggetti o denaro ripetendo il recupero.

## 4. Aspetto, navigazione e interazione

### Direzione artistica • Diorama 3D contemporaneo

Costruisci una stanza tridimensionale a sezione aperta, come un modellino architettonico illuminato dall'interno. Realismo stilizzato, proporzioni credibili e dettagli leggermente ingranditi per facilitare la lettura. Il contrasto fra la camera vissuta e la precisione della tecnologia è il motivo visivo ricorrente. Niente marchi reali.

**Prima inquadratura.** Camera3D ortografica a tre quarti, circa 35° di elevazione e 45° di azimut. Due pareti, pavimento con bordo smussato, fondo blu profondo sfumato. Scrivania in legno sotto la finestra a sinistra, monitor con schermata di avvio, vecchio tower color avorio a destra della sedia, modem a parete, multipresa e cavi che seguono il battiscopa. Lascia libero il posto del secondo PC, suggerito da una stuoia antistatica. Una tazza, una pianta e un paio di cuffie danno la scala. La sedia non deve nascondere la macchina. Mantieni il tower leggibile anche a 1280×720.

**Modellazione.** Costruisci asset modulari riutilizzabili. Per il tower separa telaio con spigoli smussati, pannello frontale, feritoie, piedini, pulsante incassato, griglia, rotore e LED. Usa materiali PBR con differenze visibili di rugosità tra acciaio satinato, plastica opaca, gomma e legno. Cavi curvi con spessore, ombre di contatto e leggere variazioni di colore. Se mancano modelli, genera vere mesh procedurali con smussi e normali corrette. Le primitive grezze sono ammesse durante la costruzione. Sostituiscile prima della consegna. A distanza riduci i dettagli della griglia per evitare sfarfallio.

**Luce e movimento.** Luce calda radente dalla finestra e riempimento freddo del monitor. Ombre morbide sotto i mobili. All'accensione il LED pulsa una volta, il rotore accelera e il monitor passa dal nero al grafico del carico. Durante il blackout si spengono le luci dei dispositivi, resta la luce esterna e la presa diventa il punto di interesse. In Eco il rotore rallenta. Ogni cambiamento segue lo stato simulato. Dal garage in poi usa l'acciaio, l'illuminazione lineare e il ritmo dei rack per rendere visibile la crescita. Conserva il tower originale come cimelio.

**Regia e selezione.** Nella demo usa un angolo fisso con zoom graduale, trascinamento su spazio vuoto e comando Centra stanza. Quando apri una scheda, ricomponi la vista nello spazio rimasto senza coprire l'oggetto. Evidenzia la selezione con un sottile anello sul pavimento. Le aree cliccabili di presa e modem possono essere più grandi del modello. Usa raycast su livelli di collisione dedicati, escludi oggetti decorativi e intercetta prima gli input dei pannelli. Se il movimento ridotto è attivo, cambia inquadratura senza animazione. Nessuna rotazione libera nella prima versione.

### Interfaccia • Strumenti di gestione

Disegna l'interfaccia con Control e Container in un CanvasLayer indipendente dal mondo 3D. Crea un Theme condiviso con tipografia sans serif leggibile, cifre tabulari per le metriche e icone vettoriali coerenti. Sfondo grafite #101721, pannelli #1B2634, testo #F1F5F9, secondario #AABDD0, attività #61DFC0, avviso #FFC16B, guasto #FF7979. Pannelli quasi opachi, bordi sottili, angoli da 12 px e spaziature su multipli di 4 px. Evita l'effetto neon diffuso, i riflessi sul testo e le griglie di riquadri identici.

- A 1440×900 usa margini di 24 px, barra superiore alta circa 64 px, pannello contestuale largo 340 px e navigazione inferiore compatta. Testo normale 16 px, titoli 22 px, saldo 28 px. Adatta i valori alle preferenze del giocatore. Mantieni le cifre ferme quando il saldo cambia.
- Scheda del tower con nome modificabile, stato testuale, interruttore, selettore Normale/Eco e barre per CPU, RAM e disco con valori e unità. Sotto mostra il cliente e il guadagno. Nell'anteprima Eco indica insieme il risparmio in watt e la capacità sacrificata. Una sola azione primaria per scheda.
- Esempio critico con radio e secondo tower. La barra della potenza passa da 200/260 W a una proiezione tratteggiata di 280/260 W. Scrivi «Mancano 20 W» e indica quale macchina cambierà stato. Il contatore reale resta a 200 W fino alla conferma. Nessuna informazione affidata al solo colore.
- Transizioni dei pannelli da 160 a 220 ms. Mostra il grafico dell'ultimo minuto nel Bilancio usando campioni reali, lasciando vuoto il periodo ancora privo di dati. Nella stanza mostra solo le etichette necessarie all'azione corrente.

### Implementazione e controllo visivo

Separa RoomView3D, CameraRig, TowerView, LightingController e HUD. La simulazione non conosce coordinate di rendering, animazioni o materiali. Usa scene istanziabili, materiali condivisi, illuminazione statica per l'ambiente e poche luci mobili. I LED usano materiali emissivi, senza creare una luce per ogni dispositivo. Prevedi profili Qualità ed Efficienza con ombre, riflessi e particelle scalabili. Mantieni nitidi i testi quando riduci la risoluzione del mondo. Obiettivi da misurare su hardware dichiarato, 60 FPS a 1080p su Windows e 30 FPS stabili su iPhone in Efficienza. Documenta i risultati solo se misurati.

Prima di moltiplicare gli asset, completa una porzione rappresentativa con scrivania, tower, luce e scheda interattiva. Alla fine della fase 2 cattura dal gioco, se possibile, tre schermate in docs/screenshots/ con stanza al tramonto, tower acceso e previsione di sovraccarico. Verifica anche 1280×720 e 19,5:9. Correggi compenetrazioni, pannelli tagliati, testo illeggibile e oggetti occultati. Se manca un ambiente grafico, registra la verifica come pendente. Un test senza finestra non basta a confermare la resa visiva.

Su Windows progetta a 1440×900 e verifica 1280×720, 1920×1080 e finestra ridimensionata. La stanza occupa almeno metà dell'area utile a pannelli chiusi. Barra alta con saldo, margine/min, potenza, rete e tempo. Al centro stanza interattiva con posizioni di installazione visibili solo in modalità costruzione. A destra scheda contestuale richiudibile. In basso Stanza, Clienti, Acquisti e Bilancio. Aggiungi le altre sezioni solo quando funzionano. Il registro eventi si apre da un indicatore con conteggio, evita notifiche ripetute.

Seleziona un PC per vedere clienti, carichi, consumi, profilo energetico e azioni. Seleziona un cliente per evidenziare dove gira. Seleziona un collo di bottiglia per confrontare due soluzioni e il loro costo. L'anteprima riusa la simulazione su una copia dello stato. Mostra differenza prima/dopo in watt, qualità e margine. Annullare non cambia né saldo né sequenza casuale.

Mouse, tastiera e touch condividono le azioni. Clic o tap seleziona, secondo clic sullo slot conferma il posizionamento. Trascinamento facoltativo. Spazio pausa, 1 e 3 velocità, Esc chiude il pannello superiore. Focus da tastiera visibile. Nessuna informazione essenziale disponibile solo al passaggio del mouse. Prevedi testi scalabili, icone oltre al colore, animazioni ridotte e volumi separati. Su schermi piccoli usa pannelli dal basso, barra compatta e disposizione orizzontale. Evita di rimpicciolire l'intero desktop.

Suono discreto. Relè all'accensione, ventola proporzionale al carico con limite al volume complessivo, breve segnale di guasto, silenzio improvviso al blackout. Evita un suono a ogni accredito. Nella demo bastano LED, ventola animata e un feedback sonoro originale disattivabile.

## 5. Sistemi della campagna

### Clienti, reputazione e contratti

Dalla fase 3 la bacheca propone tre offerte aggiuntive, rinnovate a rotazione ogni 120 secondi. Un'offerta fissata resta per un giorno. Genera solo offerte tecnicamente raggiungibili nella sede attuale con al massimo un upgrade disponibile. Mostra una previsione sui prossimi 60 secondi. Il giocatore sceglie host, durata e rischio. Le offerte iniziali rimangono una rete di sicurezza.

- Standard, un giorno, qualità media richiesta 90%, tariffa base. Premium, due giorni, 98%, tariffa ×1,4. Critico, tre giorni, 99,5%, tariffa ×2 e replica obbligatoria. Sblocca queste categorie a reputazione 0, 25 e 60. Reputazione iniziale 10, globale da 0 a 100.
- Ogni giorno valuta la media delle qualità per secondo su blocchi di 600 tick dalla firma, inclusi gli zeri per guasti e sospensioni. Soglia raggiunta, +2 reputazione. Altrimenti −3 e penale pari al 15% del compenso teorico del blocco. Due blocchi falliti consecutivi chiudono il contratto. Nessuna doppia penale alla scadenza. Recesso anticipato volontario costa un minuto di tariffa e 1 reputazione, previa conferma.
- I contratti in scadenza si rinnovano solo se autorizzati. Nella scheda mostra la qualità richiesta, quella maturata e quanto tempo di fermo rimane se il resto del periodo andasse al 100%.
- Carichi dinamici. Forum costante. Radio raddoppia la rete per 60 secondi al tramonto solo nelle offerte avanzate. Negozio raddoppia CPU e rete durante i saldi. Archivio richiede spazio. Rendering paga per unità completata, accumula qualità ogni secondo fino a 120 unità, paga due minuti di tariffa alla consegna e scade a 240 secondi. I lavori a consegna non ricevono anche il ricavo continuo e non usano il sistema SLA. Avvisa dei picchi con almeno 60 secondi di anticipo.

### Acquisti e costruzione

| Modello | Prezzo cr | CPU / RAM / disco | W minimo–massimo | Ingombro |
|---|---:|---|---|---|
| Tower usato | 120 | 4 / 8 / 100 | 80–160 | 1 pavimento |
| Mini PC | 340 | 6 / 16 / 200 | 25–90 | 1 pavimento |
| Nodo standard | 850 | 16 / 32 / 500 | 100–320 | 2U |
| Nodo archivio | 1.100 | 8 / 32 / 4000 | 80–220 | 3U |
| Nodo calcolo | 2.200 | 48 / 96 / 800 | 160–650 | 4U |

Un rack da 12U costa 300 cr e occupa una casella. Ogni sede dispone di uno spazio tecnico separato per rete e climatizzazione. I nodi richiedono unità contigue libere. Puoi riordinare gratuitamente macchine spente. Rivendita al 60% del prezzo pagato, arrotondato per difetto, vietata se ospitano dati. Upgrade RAM +8 GB per 90 cr e SSD +250 GB per 130 cr, massimo due upgrade per macchina, installazione a macchina spenta. Eco sugli altri modelli dimezza CPU e riduce del 25% la potenza di base, mantenendo invariata l'escursione nominale dei watt dinamici.

Per una migrazione prenota RAM e spazio sul target, lascia lavorare l'origine per 10 secondi e trasferisci il servizio in modo atomico. Se manca il target annulla e libera la prenotazione. I collegamenti sono automatici e visibili nella vista Rete. Le ventole rendono visibile il carico. Il posizionamento determina la zona termica e lo spazio residuo.

### Sedi e obiettivi

| Sede | Accesso | Slot, potenza, rete | Affitto cr/min | Novità |
|---|---|---|---:|---|
| Camera | Inizio | 2, 260 W, 10 Mbps | 0 | Eco e primi clienti |
| Garage | Obiettivo demo + 450 cr | 6, 1,5 kW, 50 Mbps | 8 | Calore, componenti |
| Sala server | 5 clienti attivi, reputazione 20, 2.500 cr | 10, 5 kW, 250 Mbps | 45 | Rack e personale |
| Datacenter | 3 rack occupati, reputazione 45, 12.000 cr | 24, 25 kW, 1 Gbps | 180 | Ridondanza e ricerca |
| Rete regionale | 2 contratti critici conclusi, 35.000 cr | Seconda sede da 12 slot, 10 kW, 500 Mbps | +120 | Replica geografica |

I prezzi di accesso vengono spesi una volta. Fino al datacenter il trasloco sostituisce la sede precedente. Trasferisci gratuitamente macchine, contratti e inventario, consentendo una pianificazione in pausa prima della conferma. Nessuna perdita di upgrade acquistati, applica il valore più alto fra dotazione nuova e precedente. Dalla rete regionale gestisci entrambe le sedi. Potenziamenti ripetibili fuori dalla camera, +50% della capacità base di potenza o rete per livello, fino a quattro livelli. Prezzo iniziale 20% del costo della sede, raddoppia per livello e per categoria separatamente. Canone di rete iniziale per sede 2 cr/min, +2 per livello fuori dalla camera.

Per evitare che la crescita si fermi a tre offerte, aumenta la bacheca di due posti per sede e aggiungi pacchetti aziendali da 3, 5 e 10 servizi standard a partire dalla sala server. Ogni istanza occupa risorse reali e può avere un host diverso. Compenso e penali proporzionali al numero di istanze, qualità media del pacchetto, una sola variazione di reputazione. Verifica in simulazione che ogni soglia sia raggiungibile.

### Calore, elettricità e affidabilità

Dal garage dividi il pavimento in zone da massimo quattro slot. Temperatura iniziale 22 °C. Ogni secondo calcola la temperatura obiettivo = 22 + 0,045 × max(0, watt IT della zona − dissipazione installata). Aggiorna T di (obiettivo − T) / 45. Mostra la stima a regime. Ventola da 90 cr, dissipa 150 W e consuma 15 W. Climatizzatore da 450 cr, dissipa 800 W e consuma 150 W. Massimo due unità per zona. Il loro consumo grava sulla sede, escluso dal calore IT. A 34 °C avviso, a 38 °C CPU ×0,7 fino a scendere sotto 35 °C, a 45 °C spegni il nodo più caldo, cioè quello che consuma di più, e attendi 30 secondi prima di un altro arresto. Riavvio sotto 35 °C. A parità usa ID stabile.

Dal garage, con sovraccarichi dinamici, scollega in ordine i carichi a priorità bassa se la protezione è stata attivata. Altrimenti scatta il contatore della sede e il tempo continua. Offri ripartenza graduale gratuita. Non annullare il tempo trascorso. Un UPS da 600 cr protegge da un'interruzione esterna per 30 secondi fino a 1.000 W assegnati, si ricarica in 120 secondi di alimentazione normale. Non aumenta la portata del contatore.

Usura da 0 a 100. Ogni minuto acceso aggiungi 0,08 + 0,12 × utilizzo CPU + 0,5 se oltre 38 °C. A 70 avvisa, a 100 la macchina si ferma. Manutenzione preventiva di 15 secondi al 5% del prezzo base o riparazione di 45 secondi al 12%, entrambe azzerano l'usura. Il tower iniziale può sempre essere riparato gratuitamente in 45 secondi. Nessun dato perso casualmente.

### Automazione, ricerca e personale

Dalla sala server puoi assumere un tecnico a 6 cr/min che processa in sequenza le manutenzioni autorizzate e un operatore a 9 cr/min che gestisce le migrazioni automatiche. Mostra la coda, il costo previsto e l'ordine di precedenza. Licenziamento gratuito al termine dell'intervento corrente. Le azioni manuali restano disponibili.

Editor di regole con condizione, soglia, azione, priorità e limite di spesa. Esempi «Se potenza > 90% per 5 s attiva Eco sul nodo meno prioritario», «Se usura > 80 migra e ripara», «Se qualità < 95% per 10 s sposta sul nodo con più margine». Una sola modifica automatica per macchina ogni 30 secondi. Ripristino del profilo solo sotto il 75% per 15 secondi. Mai spendere oltre il budget né accettare clienti senza autorizzazione. Registro delle decisioni con motivazione e disattivazione rapida.

Dal datacenter riserva CPU libera alla ricerca con un cursore. Ogni 600 CPU-secondi effettivi genera 1 punto e consuma energia come un normale carico a priorità minima. Tre rami con due tecnologie ciascuno, costo 3 e poi 8 punti per ramo. Efficienza riduce del 10% i watt dinamici, poi del 15% i consumi del raffreddamento. Continuità abilita replica locale, poi passaggio automatico tra sedi. Operazioni sblocca previsioni a un giorno, poi manutenzioni dimezzate. Nessuna ricerca deve richiedere un contratto che essa stessa sblocca.

Una replica su un host distinto riserva l'intera RAM e il disco, usa il 10% di CPU e rete del servizio in standby. Se il primario si ferma, dopo 5 secondi passa al carico pieno. Un solo flusso di ricavo. Il rientro è manuale e non duplica i dati. Vietato firmare un contratto critico senza standby valido. Per la vittoria sopravvivi a un blackout programmato di 90 secondi della sede primaria, mantenendo tre clienti critici al 99,5% per un intero giorno. Offri prova simulata prima di iniziare. Per rendere possibile il risultato, consenti lo spostamento preventivo dei primari sulla sede secondaria durante il preavviso. Dopo i titoli continua in modalità libera o avvia uno scenario separato.

### Eventi e progressione offline

Dal garage, ogni due giorni estrai un evento con generatore casuale a seme salvato. Preavviso 60 secondi, durata 90. Ondata di caldo +5 °C ambiente, traffico locale +30% rete richiesta oppure tariffa energetica ×1,5. Alterna con opportunità facoltative come una commessa di rendering. Mai sovrapporre eventi, escludi quelli privi di contromisure accessibili. Mostra in anticipo durata, effetto e suggerimento.

Dalla fase 6, alla riapertura calcola secondi UTC trascorsi, minimo 0 massimo 8 ore reali, sempre a 1×. Se era in pausa, nessun progresso. Usa gli stessi tick, senza rendering o audio, elaborati a blocchi per mantenere reattiva la UI. Contratti e regole già autorizzati continuano. Niente nuovi eventi casuali durante l'assenza, rinvia la prossima estrazione del tempo saltato. Eventi già iniziati proseguono. Ferma il recupero al primo intervento obbligatorio, come insolvenza, blackout non recuperabile o conferma di trasloco. Riporta tempo effettivo, tempo escluso, entrate, costi, guasti e perché la simulazione si è fermata. Salva stato aggiornato e timestamp reale insieme prima di mostrare il riepilogo. Mai conteggiare due volte lo stesso periodo.

## 6. Architettura e salvataggi

Usa Godot 4.x stabile, GDScript tipizzato e renderer Mobile come base comune per il 3D su Windows e iOS. Una base di codice per desktop e mobile. Non usare plugin specifici di Windows per funzioni essenziali. Scegli una versione stabile disponibile e fissala nel README. Documentazione di riferimento [Windows](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html) e [iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html).

- Organizza project.godot nella radice, con cartelle sim/, data/, world/, ui/, art/, audio/, services/, tests/ e docs/. Escludi dalla scansione del motore build e strumenti esterni. Evita framework superflui. Crea solo moduli utili alla fase corrente.
- GameState è l'unica fonte dei dati della partita. Definizioni immutabili in JSON validato o Resource, istanze con ID stabili. Simulation avanza a tick fissi di 1 secondo simulato tramite accumulatore, indipendente dagli FPS. Usa classi RefCounted senza dipendenze da nodi grafici, orologio di sistema o input. La UI invia comandi validati e riceve snapshot ed eventi. Un comando non valido lascia intatto lo stato.
- Ordine del tick deterministico. Applica comandi e cambi programmati, aggiorna scadenze tecniche e regole, risolvi carico ed energia, calcola qualità, contabilizza il secondo, aggiorna temperatura e usura per il tick seguente, chiudi blocchi SLA e contratti, verifica obiettivi e scrivi eventi. Usa ordinamento per ID per sciogliere parità. I comandi in pausa possono aggiornare anteprime e configurazione senza far avanzare scadenze o ricavi.
- Persistenza in user:// con versione schema, versione contenuti, timestamp UTC, stato del generatore casuale, saldo e residui, sedi, inventario, clienti, code, obiettivi, eventi, statistiche e stato pausa. Scrivi su temporaneo, rileggi e valida prima della sostituzione, conserva l'ultimo file valido come backup. Se un salvataggio è di versione futura non sovrascriverlo. Se entrambi i file sono corrotti offri nuova partita senza distruggere gli originali.
- Salva ogni 30 secondi reali, dopo acquisti e scelte importanti, in uscita e in sospensione. Evita salvataggi intermedi durante transazioni e recupero offline. Un solo slot in demo, tre dalla fase 7. Impostazioni separate. Sospensione e ripresa devono registrare una sola assenza anche se l'app resta in memoria. Fino alla fase 6 riprendi dal medesimo tick.
- Test eseguibili senza finestra con runner GDScript e codice di uscita non zero in caso di fallimento. Inserisci nel README i comandi funzionanti per importazione, avvio, test ed export. Prevedi un piccolo simulatore di bilanciamento headless con strategie riproducibili. Usa risorse grafiche originali o con licenza documentata. Stringhe localizzabili fin dal primo pulsante. Italiano iniziale, inglese in fase 7.

## 7. Roadmap con criteri di uscita

### Fase 0 • Fondamenta
Ispeziona il repository e gli strumenti, crea la scena principale, impostazioni di finestra, struttura minima, README, PROGRESS.md e test di avvio. Registra eventuali vincoli dell'ambiente. Uscita quando il progetto si importa e si apre senza errori, oppure indica esplicitamente le verifiche bloccate e continua a scrivere il codice.

### Fase 1 • Simulazione della camera
Implementa dati iniziali, comandi, tempo, economia, clienti tutorial, profili, anteprime e protezione dal sovraccarico. Uscita con test numerici della sezione 3, rifiuto acquisti senza saldo e test di rollback. Due esecuzioni degli stessi comandi devono produrre lo stesso stato.

### Fase 2 • Demo Windows da far provare
Completa la sequenza della sezione 2, diorama 3D interattivo, pannelli, suoni, menu, opzioni essenziali, salvataggio con backup e ripresa. Esporta se possibile. Uscita quando entrambe le strade sono completabili, la partita sopravvive al riavvio e non compaiono controlli inattivi per funzioni future. Registra una checklist manuale e l'esito reale. Fermati qui nella prima sessione.

### Fase 3 • Economia dei clienti
Implementa bacheca, contratti, reputazione, picchi, consegne, storico entrate e costi. Rendi visibili le scadenze su una linea temporale. Testa la soglia esatta SLA, una penale, il rinnovo e il pagamento singolo di un rendering. Mantieni disponibile il tutorial.

### Fase 4 • Dal garage alla sala server
Aggiungi sedi fino alla sala server, costruzione, rack, migrazioni, calore, usura, eventi, guasti e manutenzione manuale. Un trasloco annullato deve lasciare intatta la camera. Verifica che il primo trasloco e la prima installazione a rack siano finanziabili e che un utente possa risolvere un surriscaldamento senza ricominciare.

### Fase 5 • Gestione avanzata e finale
Aggiungi personale, automazione, UPS, datacenter, ricerca, SLA critici, rete regionale e scenario conclusivo. Testa priorità, assenza di oscillazioni delle regole, limiti di budget, failover e vittoria con migrazione programmata. Simula almeno una campagna completa e registra eventuali punti morti.

### Fase 6 • Idle e bilanciamento
Implementa recupero offline, report e simulatori. Confronta 3.600 tick online e offline senza eventi casuali. Prova orologio arretrato, 8 ore, 72 ore, pausa e due riaperture consecutive. Misura il tempo di recupero con 100 macchine. Ottimizza solo dopo aver misurato e conserva la parità dei risultati. Controlla che la strategia Eco non domini ogni scelta e che la prima espansione richieda orientativamente 10–20 minuti a 1×. La campagna completa fino allo scenario conclusivo deve richiedere almeno 6–7 ore di gioco attivo, riempite da decisioni e non da attese. Registra i risultati effettivi prima di ritoccare i dati.

### Fase 7 • Edizione Windows
Tre salvataggi con conferma di sovrascrittura, traduzione inglese, tutorial ripetibile, statistiche finali, accessibilità, audio completo, icona e pacchetto Windows x86_64. Verifica con installazione pulita, percorso con spazi e caratteri accentati, diversi DPI, finestre ridimensionate e salvataggi di versioni precedenti. Documenta versione, licenze, note di rilascio, problemi aperti e cartella della build. Nessuna pubblicazione automatica.

### Fase 8 • Adattamento touch
Usa lo stesso progetto. Layout orizzontale per iPhone e iPad, aree sicure, bersagli di almeno 44×44 punti logici, pannelli a scorrimento, tap per selezionare e posizionare, zoom a due dita e pulsanti alternativi. Nessun requisito di mouse, tastiera o hover. Risparmio energetico con opzione 30 FPS, animazioni sospese in background e salvataggio alla perdita di attività. Prova rapporti 4:3 e circa 19,5:9 già su Windows. Uscita quando il tutorial si completa con solo puntatore singolo e nessuna parte della UI resta irraggiungibile.

### Fase 9 • iOS su dispositivo
Per l'export iOS prepara un Mac con Xcode e template Godot corrispondenti. Configura identificativo app e team con valori forniti dal proprietario, senza salvare segreti nel repository. Esporta il progetto Xcode e prova su iPhone e iPad reali. Verifica schermata bloccata, interruzione audio, terminazione da background, riapertura, spazi sicuri, consumo e prestazioni prolungate. Conferma che uno stato di test identico produca gli stessi risultati economici su entrambe le piattaforme. Nessuna sincronizzazione cloud prevista. Lascia TestFlight e invio allo store a una successiva autorizzazione esplicita. Una finestra Windows ridimensionata verifica il layout, non certifica la build iOS.

## 8. Test di accettazione prioritari

| Caso | Risultato atteso |
|---|---|
| 60 tick con un forum e saldo iniziale 60 | 86,80 cr, 160 W, 4/10 Mbps |
| 90 tick con radio | 120 cr, secondo PC acquistabile |
| Radio + secondo tower normale inattivo | 280 W, eccedenza 20 W, ripristino senza duplicare acquisti |
| Forum + secondo tower normale inattivo | 240 W, nessuno scatto |
| Due forum su tower normali distinti | 280 W, rilevato prima della conferma |
| Due forum su tower Eco distinti | 240 W, qualità 100%, +28,60 cr in 30 tick e obiettivo raggiunto |
| Radio e forum su host normali distinti, 450 W e 10 Mbps | Entrambi a 10/14 di qualità, poi 100% a 25 Mbps |
| Saldo esattamente pari al prezzo | Acquisto valido, nessuna insolvenza se margine positivo |
| Anteprima, pausa, annullamento | Nessun guadagno, nessun acquisto e nessun avanzamento casuale |
| Salvataggio dopo 17 secondi di obiettivo | Alla ripresa bastano altri 13 secondi validi |
| Salvataggio principale corrotto | Recupero del backup valido con messaggio leggibile |

## 9. Regola di lavoro

Alla fine di ogni fase scrivi in PROGRESS.md cosa è giocabile, cosa è stato provato, comandi e risultati, eventuali limiti e priorità successive. Distingui sempre test automatici, ispezione del codice e verifica visiva. Se trovi una contraddizione, privilegia i test numerici della demo per la camera, annota la scelta e procedi. Non sviluppare modalità multiplayer, negozi reali, servizi cloud, prestigio o editor di mod prima di completare la campagna.


