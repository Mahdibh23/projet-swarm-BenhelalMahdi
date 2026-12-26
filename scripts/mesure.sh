#!/bin/bash

URL="http://192.168.56.10:8080"
FICHIER="mesure.log"

TOTAL=0
ERREURS=0
DEBUT=$(date +%s)

echo "Début de la mesure : $(date)" | tee "$FICHIER"
echo "URL : $URL"
echo "Intervalle : 0.2 seconde"
echo "Appuyer sur CTRL+C pour terminer."
echo "-----------------------------------"

trap '
FIN=$(date +%s)
DUREE=$((FIN - DEBUT))

echo ""
echo "========== BILAN =========="
echo "Durée : ${DUREE} secondes"
echo "Requêtes totales : $TOTAL"
echo "Requêtes en erreur : $ERREURS"

if [ "$TOTAL" -gt 0 ]; then
    SUCCES=$((TOTAL - ERREURS))
    echo "Requêtes réussies : $SUCCES"
    awk -v s="$SUCCES" -v t="$TOTAL" \
      "BEGIN {printf \"Disponibilité : %.2f%%\n\", s/t*100}"
fi

echo "Fin : $(date)"
' INT

while true; do
    CODE=$(curl -s -o /dev/null \
      --max-time 2 \
      -w "%{http_code}" "$URL")

    TOTAL=$((TOTAL + 1))

    if [ "$CODE" = "200" ]; then
        echo "$(date '+%H:%M:%S') $CODE OK" | tee -a "$FICHIER"
    else
        ERREURS=$((ERREURS + 1))
        echo "$(date '+%H:%M:%S') $CODE ERREUR" | tee -a "$FICHIER"
    fi

    sleep 0.2
done
