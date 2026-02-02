#!/bin/bash
set -e

# Function to read from secret file
get_secret() {
    if [ -f "$1" ]; then
        cat "$1"
    else
        echo "$2"
    fi
}

# Read database password from secrets
WP_DB_PASSWORD=$(get_secret "/run/secrets/db_password" "${WP_DB_PASSWORD}")

# Read WordPress credentials from secrets file
if [ -f "/run/secrets/credentials" ]; then
    echo "Loading credentials from secrets file..."
    source /run/secrets/credentials
else
    echo "WARNING: No credentials file found at /run/secrets/credentials"
fi

# Debug: Show what credentials we're using
echo "DEBUG: WP_ADMIN_USER=${WP_ADMIN_USER}"
echo "DEBUG: WP_ADMIN_EMAIL=${WP_ADMIN_EMAIL}"
echo "DEBUG: WP_USER=${WP_USER}"

# Wait for MariaDB to be ready
echo "Waiting for MariaDB to be ready..."
while ! mysqladmin ping -h"${WP_DB_HOST%%:*}" --silent 2>/dev/null; do
    echo "MariaDB is unavailable - sleeping"
    sleep 2
done
echo "MariaDB is up!"

cd /var/www/html

# Check if WordPress is already installed
if [ ! -f "wp-config.php" ]; then
    echo "Downloading WordPress..."
    
    # Download WordPress core
    wp core download --allow-root --path=/var/www/html
    
    # Create wp-config.php
    wp config create \
        --allow-root \
        --dbname="${WP_DB_NAME}" \
        --dbuser="${WP_DB_USER}" \
        --dbpass="${WP_DB_PASSWORD}" \
        --dbhost="${WP_DB_HOST%%:*}" \
        --dbcharset="utf8mb4" \
        --dbcollate="utf8mb4_general_ci"
    
    # Install WordPress
    echo "Installing WordPress..."
    wp core install \
        --allow-root \
        --url="https://${DOMAIN_NAME}" \
        --title="Inception WordPress" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email
    
    # Create additional user (non-admin)
    echo "Creating additional user..."
    wp user create \
        --allow-root \
        "${WP_USER}" "${WP_USER_EMAIL}" \
        --user_pass="${WP_USER_PASSWORD}" \
        --role=author
    
    # Set proper permissions
    chown -R www-data:www-data /var/www/html
    chmod -R 755 /var/www/html
    
    echo "WordPress installation complete!"
else
    echo "WordPress already installed."
fi

# Create PHP-FPM run directory
mkdir -p /run/php

# Start PHP-FPM in foreground
echo "Starting PHP-FPM..."
exec php-fpm7.4 -F
