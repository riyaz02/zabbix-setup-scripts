#!/bin/bash
# install_zabbix_rocky.sh

DB_PASSWORD="strong_password_123"
ZABBIX_VER="7.0"
OS_VERSION=$(rpm -E %{rhel}) # Gets 8 or 9

echo "--- Installing Zabbix on Rocky Linux $OS_VERSION ---"

# 1. Install Repos
sudo rpm -Uvh https://repo.zabbix.com/zabbix/${ZABBIX_VER}/rhel/${OS_VERSION}/x86_64/zabbix-release-${ZABBIX_VER}-2.el${OS_VERSION}.noarch.rpm
sudo dnf clean all

# 2. Install Packages
sudo dnf module switch-to zabbix -y
sudo dnf install -y zabbix-server-mysql zabbix-web-mysql zabbix-apache-conf zabbix-sql-scripts zabbix-selinux-policy zabbix-agent mysql-server

# 3. Start DB
sudo systemctl start mysqld
sudo systemctl enable mysqld

# 4. Configure DB
mysql -u root <<EOF
CREATE DATABASE zabbix character set utf8mb4 collate utf8mb4_bin;
CREATE USER 'zabbix'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON zabbix.* TO 'zabbix'@'localhost';
SET GLOBAL log_bin_trust_function_creators = 1;
FLUSH PRIVILEGES;
EOF

# 5. Import Schema
zcat /usr/share/zabbix-sql-scripts/mysql/server.sql.gz | mysql --default-character-set=utf8mb4 -u zabbix -p"${DB_PASSWORD}" zabbix
mysql -u root -e "SET GLOBAL log_bin_trust_function_creators = 0;"

# 6. Configure Server
sudo sed -i "s/^# DBPassword=/DBPassword=${DB_PASSWORD}/" /etc/zabbix/zabbix_server.conf

# 7. Restart & Firewall
sudo systemctl restart zabbix-server zabbix-agent httpd php-fpm
sudo systemctl enable zabbix-server zabbix-agent httpd php-fpm
sudo firewall-cmd --add-service=http --permanent
sudo firewall-cmd --add-port=10051/tcp --permanent
sudo firewall-cmd --reload

echo "--- Done! Access at http://$(curl -s ifconfig.me)/zabbix ---"
