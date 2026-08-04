#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
INPUT_TSV="$ROOT_DIR/6_curated_image_metadata.tsv"
OUTPUT_TSV="$ROOT_DIR/curiosity.tsv"

if [[ ! -f "$INPUT_TSV" ]]; then
  echo "Missing input TSV: $INPUT_TSV" >&2
  exit 1
fi

normalize_key() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

hash_num() {
  local seed="$1"
  cksum <<<"$seed" | awk '{print $1}'
}

pick() {
  local idx="$1"
  shift
  local arr=("$@")
  local n="${#arr[@]}"
  if [[ "$n" -eq 0 ]]; then
    printf ''
    return
  fi
  printf '%s' "${arr[$((idx % n))]}"
}

artist_it() {
  local key="$1"
  local h="$2"
  local p1 p2 p3
  local opener
  p1="$(pick "$h" \
    "contrasti di luce" "linee morbide" "volumi netti" "ritmi geometrici" "dettagli narrativi" "tagli scenici" "atmosfere silenziose" "colori vibranti" "strutture rigorose" "gesti rapidi")"
  p2="$(pick "$((h/7+3))" \
    "nello sfondo" "nei volti" "nelle pieghe dei tessuti" "nelle proporzioni" "nel rapporto pieno-vuoto" "nelle diagonali" "nelle ombre" "nel ritmo dei piani" "nelle superfici" "nei punti focali")"
  p3="$(pick "$((h/13+11))" \
    "firma visiva" "impronta stilistica" "voce personale" "coerenza compositiva" "energia pittorica" "grammatica formale" "identita visiva" "tensione narrativa" "mano riconoscibile" "tratto distintivo")"
  opener="$(pick "$((h/19+5))" \
    "$key prova a cercare" \
    "Nel suo lavoro, $key prova a cercare" \
    "Nel suo stile, $key prova a cercare" \
    "Nei suoi dipinti, $key prova a cercare")"
  printf "%s %s %s: spesso diventano la sua %s." "$opener" "$p1" "$p2" "$p3"
}

artist_en() {
  local key="$1"
  local h="$2"
  local p1 p2 p3
  local opener
  p1="$(pick "$h" \
    "light contrasts" "soft lines" "sharp volumes" "geometric rhythms" "narrative details" "dramatic cuts" "quiet atmospheres" "vibrant colors" "strict structures" "quick gestures")"
  p2="$(pick "$((h/7+3))" \
    "in the background" "in facial features" "in fabric folds" "in proportions" "in solid-empty balance" "in diagonals" "in shadows" "in spatial rhythm" "across surfaces" "in focal points")"
  p3="$(pick "$((h/13+11))" \
    "visual signature" "stylistic fingerprint" "personal voice" "compositional consistency" "painterly energy" "formal grammar" "visual identity" "narrative tension" "recognizable hand" "distinctive mark")"
  opener="$(pick "$((h/19+5))" \
    "With this work, $key invites you to notice" \
    "With $key, look for" \
    "$key often builds scenes through" \
    "In $key's works, watch for")"
  printf "%s %s %s: these often become the artist's %s." "$opener" "$p1" "$p2" "$p3"
}

style_it() {
  local key="$1"
  local h="$2"
  local p1 p2 p3
  p1="$(pick "$h" \
    "palette" "ritmo compositivo" "trattamento della luce" "profondita spaziale" "materia pittorica" "contorno delle forme" "ordine visivo" "dinamica delle linee" "sintesi delle forme" "temperatura cromatica")"
  p2="$(pick "$((h/5+9))" \
    "piu stabile" "piu dinamico" "piu teatrale" "piu analitico" "piu emotivo" "piu decorativo" "piu essenziale" "piu monumentale" "piu narrativo" "piu sperimentale")"
  p3="$(pick "$((h/17+4))" \
    "equilibrio e tensione" "ordine e sorpresa" "misura e slancio" "struttura e gesto" "realta e interpretazione" "forma e atmosfera" "linea e colore" "volume e superficie" "tempo e movimento" "regola e deviazione")"
  printf "Nello stile %s osserva %s e impianto %s: e qui che emerge il dialogo tra %s." "$key" "$p1" "$p2" "$p3"
}

style_en() {
  local key="$1"
  local h="$2"
  local p1 p2 p3
  p1="$(pick "$h" \
    "palette" "compositional rhythm" "light handling" "spatial depth" "paint texture" "edge treatment" "visual order" "line dynamics" "shape simplification" "color temperature")"
  p2="$(pick "$((h/5+9))" \
    "more stable" "more dynamic" "more theatrical" "more analytical" "more emotional" "more decorative" "more essential" "more monumental" "more narrative" "more experimental")"
  p3="$(pick "$((h/17+4))" \
    "balance and tension" "order and surprise" "measure and momentum" "structure and gesture" "reality and interpretation" "form and atmosphere" "line and color" "volume and surface" "time and motion" "rule and deviation")"
  printf "In %s, watch the %s and the %s setup: that is where %s meet." "$key" "$p1" "$p2" "$p3"
}

period_it() {
  local key="$1"
  local h="$2"
  local p1 p2 p3
  p1="$(pick "$h" \
    "linguaggi religiosi" "scienza e osservazione" "centralita dell'individuo" "nuove committenze" "circolazione delle idee" "teatralita visiva" "sperimentazione tecnica" "aspirazione al realismo" "simbolismo colto" "ricerca della modernita")"
  p2="$(pick "$((h/3+6))" \
    "nelle composizioni" "nei soggetti scelti" "nei materiali" "nella scala delle opere" "nei contrasti cromatici" "nelle prospettive" "nelle iconografie" "nel rapporto col pubblico" "nei dettagli simbolici" "nella costruzione dello spazio")"
  p3="$(pick "$((h/11+2))" \
    "contesto storico" "clima culturale" "orizzonte politico" "sensibilita collettiva" "domanda sociale" "immaginario condiviso" "tecniche in evoluzione" "committenti attivi" "idee in conflitto" "nuove priorita visive")"
  printf "Nel periodo %s si sente l'influenza di %s: guarda come cambia %s rispetto al %s." "$key" "$p1" "$p2" "$p3"
}

period_en() {
  local key="$1"
  local h="$2"
  local p1 p2 p3
  p1="$(pick "$h" \
    "religious languages" "science and observation" "focus on the individual" "new patronage systems" "circulation of ideas" "visual theatricality" "technical experimentation" "drive toward realism" "learned symbolism" "search for modernity")"
  p2="$(pick "$((h/3+6))" \
    "in composition" "in chosen subjects" "in materials" "in scale" "in color contrasts" "in perspective choices" "in iconography" "in audience relationship" "in symbolic details" "in spatial construction")"
  p3="$(pick "$((h/11+2))" \
    "historical context" "cultural climate" "political horizon" "collective sensibility" "social demand" "shared imagination" "evolving techniques" "active patrons" "competing ideas" "new visual priorities")"
  printf "In the %s period, you can feel the impact of %s: notice how %s shift with the %s." "$key" "$p1" "$p2" "$p3"
}

is_usable_key() {
  local t
  t="$(tr '[:upper:]' '[:lower:]' <<<"$1")"
  [[ -n "$t" ]] || return 1
  [[ "$t" == "unknown" || "$t" == "n/a" ]] && return 1
  [[ "$t" == *"unknown"* ]] && return 1
  return 0
}

{
  printf 'type\tkey\tcuriosity_IT\tcuriosity_EN\n'

  # artists
  awk -F'\t' '
    NR==1 { for(i=1;i<=NF;i++) h[$i]=i; next }
    {
      k=$h["Artist"];
      gsub(/^[ \t]+|[ \t]+$/, "", k);
      if(k!="") print k;
    }' "$INPUT_TSV" | sort -u | while IFS= read -r key; do
      key="$(normalize_key "$key")"
      if ! is_usable_key "$key"; then
        continue
      fi
      h="$(hash_num "artist|$key")"
      it="$(artist_it "$key" "$h")"
      en="$(artist_en "$key" "$h")"
      printf 'artist\t%s\t%s\t%s\n' "$key" "$it" "$en"
    done

  # styles
  awk -F'\t' '
    NR==1 { for(i=1;i<=NF;i++) h[$i]=i; next }
    {
      k=$h["Label_EN"];
      gsub(/^[ \t]+|[ \t]+$/, "", k);
      if(k=="") {
        k=$h["Artistic_Style"];
        gsub(/^[ \t]+|[ \t]+$/, "", k);
      }
      if(k!="") print k;
    }' "$INPUT_TSV" | sort -u | while IFS= read -r key; do
      key="$(normalize_key "$key")"
      if ! is_usable_key "$key"; then
        continue
      fi
      h="$(hash_num "style|$key")"
      it="$(style_it "$key" "$h")"
      en="$(style_en "$key" "$h")"
      printf 'style\t%s\t%s\t%s\n' "$key" "$it" "$en"
    done

  # periods
  awk -F'\t' '
    NR==1 { for(i=1;i<=NF;i++) h[$i]=i; next }
    {
      k=$h["Period"];
      gsub(/^[ \t]+|[ \t]+$/, "", k);
      if(k!="") print k;
    }' "$INPUT_TSV" | sort -u | while IFS= read -r key; do
      key="$(normalize_key "$key")"
      if ! is_usable_key "$key"; then
        continue
      fi
      h="$(hash_num "period|$key")"
      it="$(period_it "$key" "$h")"
      en="$(period_en "$key" "$h")"
      printf 'period\t%s\t%s\t%s\n' "$key" "$it" "$en"
    done
} > "$OUTPUT_TSV"

echo "Generated: $OUTPUT_TSV"
wc -l "$OUTPUT_TSV"
