#!/bin/bash
# monitor_recursos.sh - Genera alertas si CPU/RAM superan 80% o el disco 90%

export LC_ALL=C

CPU_LIMIT="${CPU_LIMIT:-80}"
RAM_LIMIT="${RAM_LIMIT:-80}"
DISK_LIMIT="${DISK_LIMIT:-90}"
LOG_FILE="${LOG_FILE:-/var/log/monitor_recursos.log}"

# Escribe una alerta en el log: $1=recurso $2=uso $3=proceso $4=pid
registrar_alerta() {
    {
        echo "[$(date '+%Y-%m-%d %H:%M:%S')]"
        echo "ALERTA: $1 excedido"
        echo "Uso actual: $2%"
        echo "Proceso: $3"
        echo "PID: $4"
        echo ""
    } >> "$LOG_FILE"
}

# Devuelve "PID NOMBRE" del proceso que más consume (pcpu o pmem)
proceso_top() {
    ps -eo pid,comm --sort=-"$1" --no-headers | head -n 1
}

# --- CPU ---
cpu_idle=$(top -bn2 -d1 | grep "Cpu(s)" | tail -n1 | sed 's/.*, *\([0-9.]*\) *id.*/\1/')
[ -z "$cpu_idle" ] && cpu_idle=100
cpu_usage=$(awk -v idle="$cpu_idle" 'BEGIN { printf "%d", 100 - idle }')
if [ "$cpu_usage" -gt "$CPU_LIMIT" ]; then
    read -r pid nombre <<< "$(proceso_top pcpu)"
    registrar_alerta "CPU" "$cpu_usage" "$nombre" "$pid"
fi

# --- RAM ---
ram_usage=$(free | awk '/^Mem:/ { printf "%d", $3 / $2 * 100 }')
if [ "$ram_usage" -gt "$RAM_LIMIT" ]; then
    read -r pid nombre <<< "$(proceso_top pmem)"
    registrar_alerta "RAM" "$ram_usage" "$nombre" "$pid"
fi

# --- DISCO (partición raíz) ---
disk_usage=$(df / | awk 'NR==2 { gsub("%", "", $5); print $5 }')
if [ "$disk_usage" -gt "$DISK_LIMIT" ]; then
    read -r pid nombre <<< "$(proceso_top pcpu)"
    registrar_alerta "DISCO" "$disk_usage" "$nombre (mayor actividad)" "$pid"
fi
