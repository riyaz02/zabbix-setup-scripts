#!/bin/bash
# install_zabbix_ubuntu.sh

DB_PASSWORD="strong_password_123"
ZABBIX_VER="7.0"
UBUNTU_CODENAME=$(lsb_release -sc)

echo "--- Installing Zabbix 7.0 on Ubuntu ($UBUNTU_CODENAME) ---"

# 1. Update & Repos
sudo apt update -y
wget https://repo.zabbix.com/zabbix/${ZABBIX_VER}/ubuntu/pool/main/z/zabbix-release/zabbix-release_${ZABBIX_VER}-2+ubuntu${UBUNTU_CODENAME}_all.deb
sudo dpkg -i zabbix-release_*.deb
sudo apt update -y

# 2. Install Packages
sudo apt install -y zabbix-server-mysql zabbix-frontend-php zabbix-apache-conf zabbix-sql-scripts zabbix-agent mysql-server

# 3. Configure DB
sudo service mysql start
sudo mysql -u root <<EOF
CREATE DATABASE zabbix character set utf8mb4 collate utf8mb4_bin;
CREATE USER 'zabbix'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON zabbix.* TO 'zabbix'@'localhost';
SET GLOBAL log_bin_trust_function_creators = 1;
FLUSH PRIVILEGES;
EOF

# 4. Import Schema
ZABBIX_SQL_FILE=$(ls /usr/share/zabbix-sql-scripts/mysql/server.sql.gz | head -n 1)
zcat "$ZABBIX_SQL_FILE" | sudo mysql --default-character-set=utf8mb4 -u zabbix -p"${DB_PASSWORD}" zabbix
sudo mysql -u root -e "SET GLOBAL log_bin_trust_function_creators = 0;"

# 5. Configure Server
sudo sed -i "s/^# DBPassword=/DBPassword=${DB_PASSWORD}/" /etc/zabbix/zabbix_server.conf

# 6. Restart
sudo systemctl restart zabbix-server zabbix-agent apache2
sudo systemctl enable zabbix-server zabbix-agent apache2

echo "--- Done! Access at http://$(curl -s ifconfig.me)/zabbix ---"
