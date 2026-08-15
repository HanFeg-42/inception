#!/bin/sh

set -e

DIR="/var/www/html"
MYSQL_PASSWORD=$(cat /run/secrets/db_password)
WP_ADMIN_PASSWORD=$(grep WP_ADMIN_PASSWORD /run/secrets/credentials | cut -d '=' -f2)
WP_USER_PASSWORD=$(grep WP_USER_PASSWORD /run/secrets/credentials | cut -d '=' -f2)

# Wait for MariaDB to be ready before doing anything (depends_on doesn't guarantee this)
echo "Waiting for MariaDB to be ready..."
until mysqladmin ping -h"mariadb" -u"${MYSQL_USER}" -p"${MYSQL_PASSWORD}" --silent; do
    sleep 2
done
echo "MariaDB is ready."

# First-run check: does wp-config.php already exist?
if [ ! -f "$DIR/wp-config.php" ]; then
    echo "First run: installing WordPress..."

    cd "$DIR"

    # Download WordPress core files (if not already present from image build)
    wp core download --allow-root

    # Generate wp-config.php with DB connection details
    wp config create \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${MYSQL_PASSWORD}" \
        --dbhost="mariadb" \
        --allow-root

    # Install WordPress: creates admin user, sets site title/URL, fills DB tables
    wp core install \
        --url="${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --allow-root

    # Create the second, non-administrator user
    wp user create "${WP_USER}" "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PASSWORD}" \
        --allow-root

    echo "WordPress installation complete."
else
    echo "WordPress already installed, skipping setup."
fi

# Start PHP-FPM in the foreground as the container's main process (PID 1)
exec php-fpm83 -F