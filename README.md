# Proyecto de Sistemas Operativos - Servidor Linux

Servidor Linux con Apache (dos sitios con virtual hosts), MariaDB, respaldos automáticos, tareas programadas con cron y monitoreo de recursos mediante scripts Bash.

**Autor:** Isaac Ugalde
**Curso:** Sistemas Operativos - UISIL
**Entorno:** Ubuntu 26.04 en VirtualBox

## Estructura del repositorio

- `scripts/`: `backup_db.sh` (respaldo comprimido) y `monitor_recursos.sh` (monitoreo)
- `config/`: virtual hosts de Apache y crontab
- `sitios/`: HTML y CSS de `empresa.local` y `curso.local`
- `sql/`: esquema y datos de prueba de la base `proyecto_db`
- `docs/`: documentación técnica completa (`documentacion.md`)
- `evidencias/`: capturas del sistema funcionando

## Documentación

Toda la instalación y configuración está en [docs/documentacion.md](docs/documentacion.md).
