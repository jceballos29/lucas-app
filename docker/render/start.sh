#!/bin/sh
# Arranque del contenedor combinado (Nginx + PHP-FPM + worker de correo) para PaaS (Render / Koyeb / Railway).
set -eu

export PORT="${PORT:-10000}"

# Si se suministra el certificado CA de MySQL (p. ej. Aiven) como variable de entorno DB_SSL_CA_PEM, se escribe en /tmp.
if [ -n "${DB_SSL_CA_PEM:-}" ]; then
    printf '%s\n' "$DB_SSL_CA_PEM" > /tmp/db-ca.pem
    chmod 644 /tmp/db-ca.pem
    export DB_SSL_CA=/tmp/db-ca.pem
    export DB_SSL=1
fi

mkdir -p /var/www/html/storage/adjuntos
chown -R www-data:www-data /var/www/html/storage

# Renderizar configuración de Nginx con el puerto dinámico asignado por el PaaS.
envsubst '${PORT}' < /etc/nginx/templates/lucas.conf.template > /etc/nginx/conf.d/lucas.conf

# Worker de correo y mantenimiento diario en segundo plano (corre como www-data).
su -s /bin/sh www-data -c '
  n=0
  while true; do
    php /var/www/html/scripts/enviar-cola.php >/dev/null 2>&1 || true
    n=$((n + 1))
    if [ $((n % 17280)) -eq 0 ]; then
      php /var/www/html/scripts/mantenimiento.php >/dev/null 2>&1 || true
      php /var/www/html/scripts/procesar-recurrentes.php >/dev/null 2>&1 || true
    fi
    sleep 5
  done
' &

# PHP-FPM en segundo plano y Nginx en primer plano (proceso principal del contenedor).
php-fpm -D
exec nginx -g 'daemon off;'
