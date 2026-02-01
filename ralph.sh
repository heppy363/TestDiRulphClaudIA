#!/bin/bash
# Ralph Wiggum - Autonomous Agent Loop (Windows/Git-Bash Optimized)

set -e

# --- CONFIGURAZIONE PERCORSI ---
# Percorso nativo Windows per Git-Bash
CLAUDE_BIN="C:/Users/heppy/.local/bin/claude.exe"
# -------------------------------

# Impostazioni predefinite
TOOL="claude"
MAX_ITERATIONS=20  # Aumentato per gestire più User Stories

# Parsing degli argomenti
while [[ $# -gt 0 ]]; do
  case $1 in
    --tool) TOOL="$2"; shift 2 ;;
    --tool=*) TOOL="${1#*=}"; shift ;;
    *) if [[ "$1" =~ ^[0-9]+$ ]]; then MAX_ITERATIONS="$1"; fi; shift ;;
  esac
done

# Percorsi assoluti protetti da spazi
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRD_FILE="$SCRIPT_DIR/prd.json"
PROGRESS_FILE="$SCRIPT_DIR/progress.txt"

# Inizializzazione file di progresso
echo "# Ralph Progress Log - Inizio sessione: $(date)" > "$PROGRESS_FILE"

echo "-------------------------------------------------------"
echo "RALPH AVVIATO: Missione NetScanner"
echo "Tool: $TOOL | Iterazioni: $MAX_ITERATIONS"
echo "-------------------------------------------------------"

for i in $(seq 1 $MAX_ITERATIONS); do
  echo ""
  echo ">>> ITERAZIONE $i DI $MAX_ITERATIONS"
  
  # DEFINIZIONE DEL PROMPT DI INNESCO
  # Questo spinge Claude a guardare il PRD e lavorare sulla prima US non completata
  PROMPT="Analizza il file prd.json. Individua la prima User Story con 'passes': false e implementala completamente seguendo i criteri di accettazione. Usa 'uv' per gestire il progetto. Dopo aver implementato e testato la US, aggiorna il campo 'passes': true nel file prd.json. Quando hai finito il compito attuale, termina scrivendo <promise>COMPLETE</promise>."

  # ESECUZIONE
  if [[ "$TOOL" == "amp" ]]; then
    # Se usi amp, passiamo il PRD come contesto
    OUTPUT=$(cat "$PRD_FILE" | amp --dangerously-allow-all 2>&1 | tee -a "$PROGRESS_FILE") || true
  else
    # Esecuzione Claude Code con il prompt di innesco
    # Puliamo l'input da eventuali caratteri nulli (comune su Windows)
    OUTPUT=$(echo "$PROMPT" | "$CLAUDE_BIN" --dangerously-skip-permissions --print 2>&1 | tee -a "$PROGRESS_FILE") || true
  fi

  # VERIFICA SEGNALE DI COMPLETAMENTO
  if echo "$OUTPUT" | grep -q "<promise>COMPLETE</promise>"; then
    echo "-------------------------------------------------------"
    echo "Ralph: Task completato con successo nell'iterazione $i!"
    echo "Controllo se ci sono altre User Stories nel prossimo giro..."
    echo "-------------------------------------------------------"
  fi

  # Piccolo delay per evitare race conditions sul file system di Windows
  sleep 2
done

echo ""
echo "Ralph ha raggiunto il limite di iterazioni."
exit 0