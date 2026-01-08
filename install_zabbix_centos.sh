#!/bin/bash
# install_zabbix_centos.sh

DB_PASSWORD="strong_password_123"
ZABBIX_VER="7.0" # Ensure 7.0 supports EL7, otherwise switch to 6.0 LTS

echo "--- Installing Zabbix on CentOS 7 ---"

# 1. Install Repos
sudo yum install -y epel-release
sudo rpm -Uvh https://repo.zabbix.com/zabbix/${ZABBIX_VER}/rhel/7/x86_64/zabbix-release-${ZABBIX_VER}-2.el7.noarch.rpm
sudo yum clean all

# 2. Install Packages (MariaDB instead of MySQL usually on CentOS)
sudo yum install -y zabbix-server-mysql zabbix-web-mysql zabbix-apache-conf zabbix-agent mariadb-server

# 3. Start DB
sudo systemctl start mariadb
sudo systemctl enable mariadb

# 4. Configure DB
mysql -u root <<EOF
CREATE DATABASE zabbix character set utf8mb4 collate utf8mb4_bin;
CREATE USER 'zabbix'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON zabbix.* TO 'zabbix'@'localhost';
FLUSH PRIVILEGES;
EOF

# 5. Import Schema
# CentOS path is slightly different
zcat /usr/share/doc/zabbix-server-mysql*/create.sql.gz | mysql -u zabbix -p"${DB_PASSWORD}" zabbix

# 6. Configure Server
sudo sed -i "s/^# DBPassword=/DBPassword=${DB_PASSWORD}/" /etc/zabbix/zabbix_server.conf

# 7. Restart & Firewall
sudo systemctl restart zabbix-server zabbix-agent httpd
sudo systemctl enable zabbix-server zabbix-agent httpd
# Open ports if firewalld is running
sudo firewall-cmd --add-service=http --permanent
sudo firewall-cmd --add-port=10051/tcp --permanent
sudo firewall-cmd --reload

echo "--- Done! Access at http://$(curl -s ifconfig.me)/zabbix ---"
