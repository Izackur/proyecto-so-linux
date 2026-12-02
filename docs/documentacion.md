# Documentación Técnica - Proyecto de Sistemas Operativos

**Autor:** Isaac Ugalde | **Curso:** Sistemas Operativos | **Entorno:** Ubuntu 26.04 en VirtualBox

## 1. Arquitectura del sistema

Un único servidor Ubuntu que aloja dos sitios web con Apache, una base de datos MariaDB, scripts Bash para respaldo y monitoreo, tareas programadas con cron, y un repositorio en GitHub.

```
Navegador --> Apache2 --> /var/www/empresa.local  (empresa.local)
                      \-> /var/www/curso.local    (curso.local)

MariaDB (proyecto_db) --> backup_db.sh (cron) --> /var/backups/proyecto

monitor_recursos.sh (cron, cada minuto) --> /var/log/monitor_recursos.log
```

## 2. Configuración del servidor web

Se instaló Apache2 y se verificó que estuviera activo:

```bash
sudo apt update
sudo apt install -y apache2
sudo systemctl enable --now apache2
systemctl status apache2
```

Cada sitio tiene su propio directorio en `/var/www/` con su `index.html` y `style.css`:

```bash
sudo mkdir -p /var/www/empresa.local /var/www/curso.local
sudo cp sitios/empresa.local/* /var/www/empresa.local/
sudo cp sitios/curso.local/* /var/www/curso.local/
sudo chown -R www-data:www-data /var/www/empresa.local /var/www/curso.local
```

![Apache activo](../evidencias/01-apache-status.png)

## 3. Configuración de dominios

Cada dominio tiene su Virtual Host en `config/apache/`. Se copiaron a `sites-available` y se activaron:

```bash
sudo cp config/apache/*.conf /etc/apache2/sites-available/
sudo a2ensite empresa.local.conf
sudo a2ensite curso.local.conf
sudo a2dissite 000-default.conf
sudo apache2ctl configtest
sudo systemctl reload apache2
```

Como los dominios son locales, se agregaron a `/etc/hosts`:

```bash
echo '127.0.0.1   empresa.local www.empresa.local curso.local www.curso.local' | sudo tee -a /etc/hosts
```

Pruebas:

```bash
curl -s http://empresa.local | grep "<title>"
curl -s http://curso.local | grep "<title>"
```

![empresa.local](../evidencias/04-empresa-local.png)
![curso.local](../evidencias/05-curso-local.png)

## 4. Instalación de base de datos

Se instaló MariaDB y se creó la base `proyecto_db` con las tablas `clientes`, `servicios` y `pedidos` (con llaves foráneas), más registros de prueba. El script está en `sql/schema.sql`.

```bash
sudo apt install -y mariadb-server
sudo systemctl enable --now mariadb
sudo mysql < sql/schema.sql
sudo mysql -e "USE proyecto_db; SHOW TABLES; SELECT * FROM clientes;"
```

![Tablas de la base de datos](../evidencias/06-mariadb-tablas.png)

## 5. Scripts Bash desarrollados

### backup_db.sh

Ubicación en el repo: `scripts/backup_db.sh`. Instalado en `/opt/proyecto-so/scripts/` con permisos `750` (solo root puede ejecutarlo, por el principio de mínimo privilegio).

Qué hace:
- Verifica si la carpeta `/var/backups/proyecto` existe y la crea si no.
- Respalda la base `proyecto_db` con `mysqldump` y la comprime con `gzip`.
- Guarda el archivo con fecha y hora, por ejemplo `backup_db_2026-12-02_10-30.sql.gz`.
- Registra el resultado (OK o ERROR) en `/var/log/backup_db.log`.

Instalación y prueba manual:

```bash
sudo mkdir -p /opt/proyecto-so/scripts
sudo cp scripts/backup_db.sh /opt/proyecto-so/scripts/
sudo chmod 750 /opt/proyecto-so/scripts/backup_db.sh
sudo /opt/proyecto-so/scripts/backup_db.sh
ls -lh /var/backups/proyecto
```

![Respaldo generado](../evidencias/07-backup-generado.png)

El script de monitoreo (`monitor_recursos.sh`) se describe en la sección 7.

## 6. Automatización con cron

El respaldo se programa en el crontab de root cada 12 horas (a las 00:00 y 12:00). La línea está guardada en `config/crontab.txt`:

```
0 */12 * * * /opt/proyecto-so/scripts/backup_db.sh
```

Se instala con:

```bash
sudo crontab config/crontab.txt
sudo crontab -l
```

Los cinco campos de tiempo son: minuto, hora, día del mes, mes y día de la semana.

Para verificar que se ejecuta, se probó primero con frecuencia de un minuto (`* * * * *`) y se comprobó la generación de los respaldos:

```bash
ls -lh /var/backups/proyecto
sudo tail /var/log/backup_db.log
sudo grep CRON /var/log/syslog | tail
```

![Crontab configurado](../evidencias/08-crontab.png)
![Respaldos generados automáticamente](../evidencias/09-respaldos-automaticos.png)

## 7. Sistema de monitoreo

Script: `scripts/monitor_recursos.sh`, instalado en `/opt/proyecto-so/scripts/` con permisos `750`.

Límites configurados:

| Recurso | Límite | Herramienta |
|---------|--------|-------------|
| CPU | 80% | `top` |
| RAM | 80% | `free` |
| Disco | 90% | `df` |
| Procesos | - | `ps` |

Funcionamiento:
- La CPU se mide con `top -bn2` (se toman dos muestras y se usa la segunda) y se calcula como `100 - porcentaje libre`.
- La RAM se calcula con `free` como memoria usada entre memoria total.
- El disco se mide con `df /`.
- Al superar un límite, el proceso responsable se identifica con `ps` ordenado por consumo de CPU o memoria. En el caso del disco se reporta el proceso con mayor actividad.
- Se registra la alerta en `/var/log/monitor_recursos.log` con fecha, hora, uso, proceso y PID.

Instalación y programación (cada minuto, en `config/crontab.txt`):

```bash
sudo cp scripts/monitor_recursos.sh /opt/proyecto-so/scripts/
sudo chmod 750 /opt/proyecto-so/scripts/monitor_recursos.sh
sudo crontab config/crontab.txt
```

Pruebas realizadas:

1. Límites forzados a un valor bajo, sin editar el script (los límites se pueden pasar como variables de entorno):

```bash
sudo env CPU_LIMIT=-1 RAM_LIMIT=-1 DISK_LIMIT=-1 /opt/proyecto-so/scripts/monitor_recursos.sh
```

![Alertas de RAM y disco](../evidencias/11-alertas-ram-disco.png)

2. Carga real de CPU con la herramienta `stress`. Como la máquina virtual tiene 4 CPUs y un solo proceso `stress` ocupa solo una, el límite se bajó a 5% únicamente para esta prueba. Con `stress` saturando todos los núcleos el sistema se congelaba, por eso se usó un solo proceso con prioridad baja (`nice -n 19`):

```bash
nice -n 19 stress --cpu 1 --timeout 40 &
sleep 5
sudo env CPU_LIMIT=5 /opt/proyecto-so/scripts/monitor_recursos.sh
```

![Alerta de CPU con el proceso stress](../evidencias/10-alerta-cpu.png)

## 8. Logs generados

| Archivo | Contenido |
|---------|-----------|
| `/var/log/backup_db.log` | Eventos de respaldo (carpeta creada, OK, ERROR) con fecha y hora |
| `/var/log/monitor_recursos.log` | Alertas de CPU, RAM y disco con el proceso responsable y su PID |
| `/var/log/apache2/` | Logs de acceso y error de cada sitio |

Ejemplo de entrada del log de monitoreo:

```
[2026-12-02 13:20:24]
ALERTA: CPU excedido
Uso actual: 9%
Proceso: stress
PID: 4598
```

Ejemplo del log de respaldo:

```
[2026-12-02 10:30:01] OK: respaldo creado /var/backups/proyecto/backup_db_2026-12-02_10-50.sql.gz (4.0K)
```

## 9. Evidencias (capturas)

### Instalación y servidor web
![Apache activo](../evidencias/01-apache-status.png)
![Página por defecto de Apache](../evidencias/02-apache-default.png)
![Verificación de la configuración](../evidencias/03-configtest.png)

### Sitios y dominios
![empresa.local](../evidencias/04-empresa-local.png)
![curso.local](../evidencias/05-curso-local.png)

### Base de datos
![Tablas y registros](../evidencias/06-mariadb-tablas.png)

### Respaldo y cron
![Respaldo generado](../evidencias/07-backup-generado.png)
![Crontab](../evidencias/08-crontab.png)
![Respaldos automáticos](../evidencias/09-respaldos-automaticos.png)

### Monitoreo
![Alerta de CPU](../evidencias/10-alerta-cpu.png)
![Alertas de RAM y disco](../evidencias/11-alertas-ram-disco.png)

### Control de versiones
![Historial de commits](../evidencias/12-git-log.png)

## 10. Conclusiones

Con este proyecto monté desde cero un servidor Linux completo en una máquina virtual con Ubuntu: dos sitios web con Apache y Virtual Hosts, una base de datos en MariaDB, respaldos comprimidos automáticos y un monitor de recursos, todo controlado con scripts en Bash, cron y un repositorio de Git.

Lo que más me pareció interesante fue ver cómo cron ejecuta los scripts solo, sin que yo haga nada, y comprobarlo con los respaldos que se iban generando cada minuto durante la prueba.

Lo que más me costó fue la prueba del monitor. Al correr `stress` con todos los núcleos de la máquina virtual, Ubuntu se congelaba por completo y tuve que reiniciar. Aprendí a usar `nice` para bajarle la prioridad y a probar el script con un solo proceso. Como un solo `stress` apenas ocupaba una cuarta parte de la CPU, tuve que bajar el límite a 5% solo para la prueba, y así el script detectó el proceso y guardó su PID en el log.

Algo también práctico que aprendí fue que los scripts se pueden probar sin editarlos, pasando los límites como variables al ejecutarlos. Así no tuve que tocar el código para hacer las pruebas.
