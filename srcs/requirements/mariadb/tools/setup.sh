#!/bin/sh

DIR="/var/lib/mysql"
MYSQL_PASSWORD=$(cat /run/secrets/db_password)
MYSQL_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)

# If the mysql system directory doesn't exist yet, this is a first-time run
if [ ! -d "$DIR/mysql" ]; then
    echo "First run: initializing MariaDB..."

    mariadb-install-db --user=mysql --datadir="$DIR"

    # Start MariaDB temporarily in the background so we can run setup SQL against it
    mariadbd --user=mysql --datadir="$DIR" --skip-networking &
    pid="$!"

    # Wait until the temp server is ready to accept commands
    until mariadb-admin ping >/dev/null 2>&1; do
        sleep 1
    done

    # Run setup SQL: create the WordPress database, user, grant privileges, set root password
    mariadb -u root <<-EOSQL
        CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE};
        CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
        CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'localhost' IDENTIFIED BY '${MYSQL_PASSWORD}';
        GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'%';
        GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'localhost';
        ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
        FLUSH PRIVILEGES;
EOSQL

    # Stop the temporary background instance cleanly
    mariadb-admin -u root -p"${MYSQL_ROOT_PASSWORD}" shutdown
    wait "$pid"

    echo "Initialization complete."
else
    echo "MariaDB already initialized, skipping setup."
fi

# Start MariaDB for real, in the foreground, as the container's main process (PID 1)
exec mariadbd --user=mysql --datadir="$DIR"