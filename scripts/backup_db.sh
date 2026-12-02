#!/bin/bash
# backup_db.sh - Respaldo comprimido de la base de datos con fecha y hora

set -o pipefail

DB_NAME="${DB_NAME:-proyecto_db}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/proyecto}"
LOG_FILE="${LOG_FILE:-/var/log/backup_db.log}"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

# Verificar si la carpeta de respaldos existe; si no, crearla
if [ ! -d "$BACKUP_DIR" ]; then
    mkdir -p "$BACKUP_DIR"
    log "INFO: carpeta $BACKUP_DIR creada"
fi

timestamp=$(date '+%Y-%m-%d_%H-%M')
backup_file="$BACKUP_DIR/backup_db_${timestamp}.sql.gz"

if mysqldump "$DB_NAME" 2>>"$LOG_FILE" | gzip > "$backup_file"; then
    backup_size=$(du -h "$backup_file" | cut -f1)
    log "OK: respaldo creado $backup_file ($backup_size)"
else
    rm -f "$backup_file"
    log "ERROR: falló el respaldo de la base $DB_NAME"
    exit 1
fi
