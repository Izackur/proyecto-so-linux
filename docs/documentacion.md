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
