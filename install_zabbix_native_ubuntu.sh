#!/bin/bash

# --- Configuration Variables ---
DB_PASSWORD="strong_password_123"
ZABBIX_VER="7.0"
UBUNTU_CODENAME=$(lsb_release -sc)

echo "----------------------------------------------------"
echo "Starting Native Zabbix Installation (Ubuntu $UBUNTU_CODENAME)"
echo "----------------------------------------------------"

# 1. Update System
sudo apt update -y

# 2. Install Zabbix Repository
echo "[1/6] Adding Zabbix Repository..."
wget https://repo.zabbix.com/zabbix/${ZABBIX_VER}/ubuntu/pool/main/z/zabbix-release/zabbix-release_${ZABBIX_VER}-2+ubuntu${UBUNTU_CODENAME}_all.deb
sudo dpkg -i zabbix-release_${ZABBIX_VER}-2+ubuntu${UBUNTU_CODENAME}_all.deb
sudo apt update -y

# 3. Install Zabbix Server, Frontend, Agent & Database
echo "[2/6] Installing Packages (Apache, MySQL, PHP, Zabbix)..."
sudo apt install -y zabbix-server-mysql zabbix-frontend-php zabbix-apache-conf zabbix-sql-scripts zabbix-agent mysql-server

# 4. Configure Database
echo "[3/6] Configuring MySQL Database..."
sudo service mysql start

# Run SQL commands to create DB and User
sudo mysql -u root <<EOF
CREATE DATABASE zabbix character set utf8mb4 collate utf8mb4_bin;
CREATE USER 'zabbix'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON zabbix.* TO 'zabbix'@'localhost';
SET GLOBAL log_bin_trust_function_creators = 1;
FLUSH PRIVILEGES;
EOF

# 5. Import Zabbix Initial Schema
echo "[4/6] Importing Zabbix Database Schema (This takes time)..."
ZABBIX_SQL_FILE=$(ls /usr/share/zabbix-sql-scripts/mysql/server.sql.gz | head -n 1)
zcat "$ZABBIX_SQL_FILE" | sudo mysql --default-character-set=utf8mb4 -u zabbix -p"${DB_PASSWORD}" zabbix

# Disable log_bin_trust_function_creators after import
sudo mysql -u root -e "SET GLOBAL log_bin_trust_function_creators = 0;"

# 6. Configure Zabbix Server Config
echo "[5/6] Configuring Zabbix Server..."
sudo sed -i "s/^# DBPassword=/DBPassword=${DB_PASSWORD}/" /etc/zabbix/zabbix_server.conf

# 7. Restart Services
echo "[6/6] Restarting Services..."
sudo systemctl restart zabbix-server zabbix-agent apache2
sudo systemctl enable zabbix-server zabbix-agent apache2

# Cleanup
rm zabbix-release_*.deb

# Final Output
PUBLIC_IP=$(curl -s ifconfig.me)
echo "----------------------------------------------------"
echo "INSTALLATION COMPLETE!"
echo "----------------------------------------------------"
echo "Access Zabbix Web UI here:"
echo "http://${PUBLIC_IP}/zabbix"
echo ""
echo "Database Password: ${DB_PASSWORD}"
echo "----------------------------------------------------"
echo "NOTE: Follow the 'Next' steps in the Web Browser to finish setup."
