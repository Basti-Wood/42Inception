# Use penultimate stable Debian
FROM debian:bullseye

# Install PHP-FPM and required extensions
RUN apt-get update && apt-get install -y \
    php7.4-fpm \
    php7.4-mysql \
    php7.4-curl \
    php7.4-gd \
    php7.4-intl \
    php7.4-mbstring \
    php7.4-soap \
    php7.4-xml \
    php7.4-xmlrpc \
    php7.4-zip \
    curl \
    mariadb-client \
    && rm -rf /var/lib/apt/lists/*

# Download and install WP-CLI
RUN curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x wp-cli.phar \
    && mv wp-cli.phar /usr/local/bin/wp

# Configure PHP-FPM to listen on port 9000
COPY conf/www.conf /etc/php/7.4/fpm/pool.d/www.conf

# Copy initialization script
COPY tools/init-wp.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/init-wp.sh

# Create necessary directories
RUN mkdir -p /var/www/html \
    && mkdir -p /run/php \
    && chown -R www-data:www-data /var/www/html

# Set working directory
WORKDIR /var/www/html

# Expose PHP-FPM port
EXPOSE 9000

ENTRYPOINT ["init-wp.sh"]
