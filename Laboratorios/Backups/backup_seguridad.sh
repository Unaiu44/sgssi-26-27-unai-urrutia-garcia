#!/bin/bash
# Copia de seguridad incremental diaria de la carpeta Seguridad

ORIGEN="/home/uurrutia44/Escritorio/Seguridad/"
DESTINO="/var/tmp/BackupsCron"
HOY=$(date +%F)

mkdir -p "$DESTINO/$HOY"

# Busca la copia anterior más reciente (distinta de la de hoy)
ANTERIOR=$(ls -1d "$DESTINO"/20[0-9][0-9]-[0-9][0-9]-[0-9][0-9] 2>/dev/null | grep -v "/$HOY$" | tail -n 1)

if [ -n "$ANTERIOR" ]; then
    rsync -a --link-dest="$ANTERIOR" "$ORIGEN" "$DESTINO/$HOY"
else
    rsync -a "$ORIGEN" "$DESTINO/$HOY"
fi
