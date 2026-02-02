#!/bin/bash
set -e

# Function to read password from secret file
get_secret() {
    if [ -f "$1" ]; then
        cat "$1"
    else
        echo "$2"
    fi
}

# Read passwords from secrets
MYSQL_ROOT_PASSWORD=$(get_secret "/run/secrets/db_root_password" "${MYSQL_ROOT_PASSWORD}")
MYSQL_PASSWORD=$(get_secret "/run/secrets/db_password" "${MYSQL_PASSWORD}")

# Debug: Print variables (remove in production)
echo "DEBUG: MYSQL_DATABASE=${MYSQL_DATABASE}"
echo "DEBUG: MYSQL_USER=${MYSQL_USER}"

# Check if database is already initialized
if [ -d "/var/lib/mysql/mysql" ]; then
    echo "Database directory exists, starting MariaDB..."
    
    # Start MariaDB temporarily to ensure user exists
    mysqld --user=mysql --datadir=/var/lib/mysql &
    MYSQL_PID=$!
    
    # Wait for MariaDB to be ready
    echo "Waiting for MariaDB to be ready..."
    for i in {1..30}; do
        if mysqladmin ping -h localhost --silent 2>/dev/null; then
            break
        fi
        sleep 1
    done
    
    # Ensure user and database exist (in case previous init failed)
    echo "Ensuring database and user exist..."
    mysql -u root -p"${MYSQL_ROOT_PASSWORD}" << EOSQL || true
CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE} CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'%';
FLUSH PRIVILEGES;
EOSQL
    
    # Stop temporary MariaDB
    mysqladmin -u root -p"${MYSQL_ROOT_PASSWORD}" shutdown 2>/dev/null || kill $MYSQL_PID 2>/dev/null || true
    sleep 2
    
else
    echo "Initializing MariaDB database..."
    
    # Initialize the data directory
    mysql_install_db --user=mysql --datadir=/var/lib/mysql
    
    # Start MariaDB temporarily for setup
    mysqld --user=mysql --datadir=/var/lib/mysql &
    
    # Wait for MariaDB to be ready
    echo "Waiting for MariaDB to be ready..."
    for i in {1..30}; do
        if mysqladmin ping -h localhost --silent 2>/dev/null; then
            break
        fi
        sleep 1
    done
    
    # Secure installation and create database/user
    echo "Creating database and user..."
    mysql -u root << EOSQL
-- Set root password
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';

-- Remove anonymous users
DELETE FROM mysql.user WHERE User='';

-- Disallow root login remotely
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');

-- Remove test database
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';

-- Create WordPress database
CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE} CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;

-- Create WordPress user with password
CREATE USER '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'%';

-- Flush privileges
FLUSH PRIVILEGES;
EOSQL

    echo "Database initialization complete."
    
    # Stop the temporary MariaDB
    mysqladmin -u root -p"${MYSQL_ROOT_PASSWORD}" shutdown
    sleep 2
fi

# Start MariaDB in foreground (PID 1)
echo "Starting MariaDB server..."
exec mysqld --user=mysql --datadir=/var/lib/mysql
