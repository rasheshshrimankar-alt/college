#!/bin/sh
set -eu

cd /var/www/html

# Prepare writable upload folders for Laravel file uploads (including Events).
mkdir -p /var/www/html/public/uploads/events
chown -R www-data:www-data /var/www/html/public/uploads
chmod -R u+rwX,g+rwX /var/www/html/public/uploads

echo "Waiting for database and applying Laravel migrations..."
attempt=1
max_attempts=12
until php artisan migrate --force; do
    if [ "$attempt" -ge "$max_attempts" ]; then
        echo "Database migrations failed after $max_attempts attempts."
        exit 1
    fi
    echo "Database is not ready yet (attempt $attempt/$max_attempts); retrying in 5 seconds..."
    attempt=$((attempt + 1))
    sleep 5
done

# Ensure the public admission form always has an initial course catalogue.
echo "Ensuring default departments and courses exist..."
php artisan db:seed --class=CourseCatalogSeeder --force

# SQLite migrations run during container startup as root. Give the Apache
# worker ownership of the SQLite file and its directory before serving requests.
if [ "${DB_CONNECTION:-sqlite}" = "sqlite" ]; then
    DB_FILE="${DB_DATABASE:-/var/www/html/database/database.sqlite}"
    case "$DB_FILE" in
        /*) ;;
        *) DB_FILE="/var/www/html/$DB_FILE" ;;
    esac
    DB_DIR="$(dirname "$DB_FILE")"
    mkdir -p "$DB_DIR"
    touch "$DB_FILE"
    chown -R www-data:www-data "$DB_DIR"
    chmod 775 "$DB_DIR"
    chmod 664 "$DB_FILE"
fi

if [ -n "${INITIAL_ADMIN_EMAIL:-}" ] || [ -n "${INITIAL_ADMIN_PASSWORD:-}" ]; then
    echo "Creating or confirming the initial administrator account..."
    php artisan db:seed --class=RenderAdminSeeder --force
fi

php artisan storage:link --force || true
php artisan config:cache
php artisan view:cache

exec "$@"
