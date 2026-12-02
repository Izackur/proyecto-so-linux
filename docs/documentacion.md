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
