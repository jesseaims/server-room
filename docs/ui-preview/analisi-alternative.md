# Server Room · Scelta dell’interfaccia

Revisione completa delle superfici principali della 0.5.0. Gioco Godot 4.7.2, Control e tema UiTheme, stile Contratto. Prototipi HTML locali per confrontare la stessa decisione in cinque identità. Il gioco resta invariato. La priorità è scegliere una macchina senza ricordare i dati della precedente.

| Ambito | Evidenza | Esito |
|---|---|---|
| Tipografia | ui/ui_theme.gd, fogli e selettore | Il nome lungo viene troncato |
| Superfici | Bacheca, sala, acquisti, gestione, bilancio | La relazione tra scelta e risultato è dispersa |
| Animazioni | ui/hud.gd, transizioni CSS | Verificato il codice, manca la riproduzione rallentata |
| Icone | ui/v_icon.gd, navigazione e frecce | Le frecce richiedono esplorazione sequenziale |
| Prestazioni | Ricostruzione e firma in ui/hud.gd | Nessuna misura FPS delle demo |

| Gravità | Posizione | Prima | Proposta | Motivo |
|---|---|---|---|---|
| Alta | ui/site_panels.gd:333 | Frecce cicliche oltre due host | Mostrare insieme le alternative, con zona e rack | Elimina il confronto a memoria |
| Alta | ui/hud.gd:1845 | La modalità di scelta cambia al terzo PC | Stesso selettore dalla camera alla rete regionale | Mantiene il gesto appreso |
| Media | ui/site_panels.gd:348 | Nome e sola CPU libera in una riga troncata | Separare identificativo e risorse, spiegare il blocco | La RAM e il disco possono impedire la firma |
| Media | ui/hud.gd:1858 | Anteprima dopo la selezione | Mostrare vincoli e raccomandazione prima del clic | Si evitano tentativi a vuoto |
| Media | ui/hud.gd:1885 | Margine totale vicino al compenso | Evidenziare il contributo stimato del contratto | Distingue la tariffa dal guadagno |
| Media | ui/hud.gd:1965 | Firma distante dalla scelta | Ripetere la destinazione nel pulsante e fissarlo in basso nelle finestre basse | Riduce gli errori |
| Media | ui/site_panels.gd:366 | Un foglio lungo raccoglie la gestione | Separare personale, laboratorio, regole e continuità in una vista dedicata | Aiuta a ritrovare le attività frequenti |
| Media | ui/hud.gd:1320 | La gestione si raggiunge dalla stanza | Accesso diretto dalla navigazione principale | Meno passaggi |
| Media | ui/hud.gd:850 | Ricostruzione al cambio di firma | Conservare scelta, focus e posizione, aggiornare i valori sul posto | Evita salti a 3× |

## Direzioni per l’intero gioco

| Demo | Identità e uso | Espansione a più sedi | Limite |
|---|---|---|---|
| A Officina | Bianco tecnico e ruggine, Work Sans. Elenco a sinistra e dettaglio a destra | Stesso schema per offerte, macchine, manutenzione e ricerca | Meno spazio al 3D |
| B Orbita | Blu notte e ciano, Outfit. Selezione spaziale | Cambiare sede e ingrandire un rack per vedere i nodi | Etichette affollate con molti rack |
| C Registro | Carta avorio e inchiostro rosso, serif e firma manuale | Fogli per cliente, libro cassa e ordini di lavoro | Richiede più lettura |
| D Quadro | Petrolio e lime, colonne e barre | Tabelle filtrabili per sede, stato e compatibilità | Maggiore densità iniziale |
| E Piccolo ISP | Lilla e crema, National Park, macchine illustrate | Raggruppare per rack e aprire i nodi a richiesta | Le illustrazioni occupano spazio |

Scartati il solo cambio di palette, che lascia le frecce, e la firma automatica, che toglierebbe al giocatore il controllo della spesa. Per il gioco completo suggerisco A con il filtro di D e la localizzazione di B alla selezione. Nella versione Godot va usato il calcolo di Simulation.preview per picchi, repliche e pacchetti.

## Verifiche e giudizio

Chrome locale in modalità headless con --screenshot a 1440×900 e 1024×600. Verifiche DOM con --dump-dom per tre offerte, scelta valida, blocco RAM e disco, firma, ripetizione, navigazione, assunzione e acquisto. Nessun errore nelle asserzioni. In A e D a 1024×600 serve scorrere per vedere tutti i dettagli. Non verificati al rallentatore, con lettore di schermo o dati reali di 100 clienti.

Giudizio sul selettore attuale: da riprogettare prima di estenderlo. I prototipi sono dimostrativi, con una firma alla volta, stato in memoria, sala statica e dati di esempio. Gestione e acquisti mostrano un flusso ciascuno. Restano da progettare in dettaglio opzioni, tutorial, pacchetti, ricerca, automazione, repliche, blackout e finale dopo la scelta.
