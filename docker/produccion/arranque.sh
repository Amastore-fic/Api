#!/bin/sh
# Script de arranque de la imagen de produccion.
#
#   web  (por defecto) Nginx + PHP-FPM + cola, en el puerto PORT
#   cola               solo el worker de la cola (para correrlo en otro contenedor)
#   cualquier otro     se ejecuta tal cual (por ejemplo: php artisan about)
set -eu
cd /var/www/html

rol="${1:-web}"

if [ "$rol" = "web" ] || [ "$rol" = "cola" ]; then
    # 1. Variables obligatorias: sin ellas la API no puede arrancar
    faltan=""
    for variable in APP_KEY APP_URL DB_HOST DB_DATABASE DB_USERNAME DB_PASSWORD MONGODB_URI; do
        eval "valor=\${$variable:-}"
        if [ -z "$valor" ]; then
            faltan="$faltan $variable"
        fi
    done
    if [ -n "$faltan" ]; then
        echo "[arranque] Faltan variables de entorno obligatorias:$faltan" >&2
        exit 1
    fi

    # 2. Carpeta de imagenes: si la plataforma monta un volumen vacio, llega como root
    mkdir -p storage/app/public/productos
    chown www-data:www-data storage/app/public storage/app/public/productos

    # 3. Cache de configuracion, rutas, vistas y eventos. Se arma aqui y no al
    #    construir la imagen porque depende de las variables de entorno
    su-exec www-data php artisan optimize
fi

if [ "$rol" = "web" ] && [ "${EJECUTAR_MIGRACIONES:-true}" = "true" ]; then
    # 4. Migraciones. Se reintenta porque la base puede tardar en aceptar conexiones
    intento=1
    until su-exec www-data php artisan migrate --force; do
        if [ "$intento" -ge 10 ]; then
            echo "[arranque] No se pudieron aplicar las migraciones." >&2
            exit 1
        fi
        echo "[arranque] La base aun no responde; reintento $intento de 10 en 5 s..." >&2
        intento=$((intento + 1))
        sleep 5
    done
fi

case "$rol" in
    web)
        case "$PORT" in
            ''|*[!0-9]*) echo "[arranque] PORT debe ser un numero (recibido: '$PORT')." >&2; exit 1 ;;
        esac
        sed "s/__PUERTO__/$PORT/" /etc/nginx/comprasegura.conf.plantilla > /etc/nginx/http.d/default.conf
        exec supervisord -c /etc/supervisord.conf
        ;;
    cola)
        exec su-exec www-data php artisan queue:work --tries=3 --backoff=60
        ;;
    *)
        exec "$@"
        ;;
esac
