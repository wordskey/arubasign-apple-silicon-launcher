# ArubaSign Apple Silicon launcher

> **Progetto non ufficiale. Non è affiliato a Aruba S.p.A. e non è supportato da Aruba.**
> "Aruba" e "ArubaSign" sono marchi dei rispettivi proprietari.
> *Unofficial project, not affiliated with or supported by Aruba S.p.A.*

Su un Mac con chip Apple Silicon (M1–M5) l'app ufficiale **ArubaSign** è lenta: avvio di
oltre 30 secondi, selezione e anteprima dei file lente. Questo script costruisce, **a partire
dalla tua installazione ufficiale**, una copia in cui l'interfaccia gira nativa ARM.
Nei nostri test l'avvio è passato da circa 33 secondi a circa 3.

## Cosa abbiamo scoperto

- ArubaSign esiste **solo per Intel (x86_64)** ed è fatta di due parti, entrambe emulate con Rosetta:
  1. l'**interfaccia** (Electron/Chromium, codice web);
  2. il **motore di firma** (Java 21, in ascolto su `localhost:50000`).
- All'avvio l'interfaccia controlla se il motore è pronto **ogni 20 secondi** (valore predefinito).
  Con l'opzione `configuration.conf`, prevista da Aruba stessa, l'intervallo scende a 0,5 s.
- La firma remota vera e propria dura circa 1–3 secondi: il tempo perso era tutto nell'interfaccia
  emulata e nell'attesa all'avvio.
- Il motore **non può** diventare nativo ARM da parte di terzi: usa una libreria nativa solo Intel
  (`libaloader.dylib`) che verifica l'integrità del codice. Questo progetto non la modifica né la aggira.

## Cosa fa lo script

1. scarica **Electron per ARM** (stessa versione di Chromium dell'app originale) da GitHub e ne verifica il checksum;
2. riusa l'interfaccia (`app.asar`) e il motore **dalla tua installazione ufficiale** (nessun file di Aruba è incluso qui);
3. imposta l'avvio più rapido del motore e il controllo ogni 0,5 s;
4. crea `~/Applications/ArubaSign ARM.app`.

L'app ufficiale non viene modificata.

## Requisiti

- Mac Apple Silicon, connessione internet (circa 110 MB);
- **ArubaSign ufficiale installato e aperto almeno una volta**, poi chiuso.

## Uso

```bash
bash install-arubasign-arm.sh            # installa o aggiorna
bash install-arubasign-arm.sh --remove   # rimuove la copia ARM
```

In alternativa, in `installer/` c'è `Installa ArubaSign ARM.app`, un doppio clic che esegue lo stesso script.
Non è firmata con un certificato Apple, quindi la prima volta macOS la blocca: dopo il primo tentativo
vai in **Impostazioni di Sistema → Privacy e sicurezza** e premi **Apri comunque**
(su macOS 14 e precedenti basta tasto destro → **Apri**).

## Se qualcosa non funziona

Riapri `Installa ArubaSign ARM.app` e scegli **Crea file diagnostica**, oppure da Terminale:

```bash
bash install-arubasign-arm.sh --diagnose
```

Sulla Scrivania compare `ArubaSign-ARM-diagnostica-<data>.txt` con versione di macOS e di ArubaSign,
stato dell'installazione, processi attivi e gli ultimi log (installazione, motore, interfaccia, log di ArubaSign).
Non contiene `ArubaSign.properties` e gli indirizzi email vengono mascherati; controllalo comunque prima di inviarlo.
I log di ogni avvio di ArubaSign ARM sono in `~/Library/Logs/ArubaSign-ARM/`.
Dopo un aggiornamento di ArubaSign ufficiale, riesegui lo script.

## Limiti e avvertenze

- **Configurazione non supportata da Aruba.** Per firme importanti tieni a disposizione l'app ufficiale.
- Il motore resta Intel (Rosetta): l'avvio non scende sotto i 2–3 secondi. La soluzione completa è una
  versione ARM da parte di Aruba: se ti serve, chiedila all'assistenza.
- Provato con firma remota PAdES di un PDF. Smart card e firma locale non sono state verificate.
- Software fornito "così com'è" (licenza MIT, vedi `LICENSE`). Usalo a tuo rischio.

## English summary

ArubaSign for macOS ships as Intel-only (Electron UI + Java engine) and runs under Rosetta on Apple
Silicon, which is slow. This script builds a copy from your own official install where the UI runs on a
native ARM Electron, the engine stays the original Intel one, and startup polling is reduced from 20 s to
0.5 s (~33 s → ~3 s startup in our tests). No Aruba files are redistributed, and Aruba's integrity check
(`libaloader.dylib`) is left untouched. Unofficial and unsupported.
