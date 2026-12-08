#!/bin/sh
#
# Multi-Site Enterprise Network (GNS3)
# End-to-End Infrastructure & Centralized Services Validation
# Target Node: HQ-Server (10.1.10.2 - Alpine Linux)
#

TARGETS="
EDGE-Loopback0:10.1.255.1
SW-EDGE-VLAN10:10.1.10.1
HSRP-VIP-VLAN20:10.1.20.3
HSRP-VIP-VLAN30:10.1.30.3
HSRP-VIP-VLAN40:10.1.40.3
HSRP-VIP-VLAN50:10.1.50.3
HSRP-VIP-VLAN60:10.1.60.3
SW-FLOOR-1-Mgmt:10.1.20.11
SW-FLOOR-2-Mgmt:10.1.20.12
SW-FLOOR-3-Mgmt:10.1.20.13
Warehouse-VLAN70:10.1.70.1
Warehouse-VLAN80:10.1.80.1
OPENWRT-MAIN-LAN:172.16.1.1
OPENWRT-REMOTE-LAN:172.16.2.1
Remote-VLAN20:10.2.20.1
Remote-VLAN30:10.2.30.1
Remote-VLAN70:10.2.70.1
Ship-RM-PC:10.2.70.10
"

echo "=== 1. Layer 3, HSRP & Cross-VPN Reachability ==="
for item in $TARGETS; do
    name="${item%%:*}"
    ip="${item#*:}"
    printf "Ping %-20s (%-13s)... " "$name" "$ip"
    if ping -c 2 -W 1 "$ip" >/dev/null 2>&1; then
        echo "OK"
    else
        echo "FAILED"
    fi
done

echo ""
echo "=== 2. Internal (corp.local) & External DNS Resolution ==="
for domain in hq-server.corp.local web.corp.local edge.corp.local openwrt-main.corp.local openwrt-remote.corp.local google.com; do
    printf "Resolve %-28s... " "$domain"
    if nslookup "$domain" 127.0.0.1 >/dev/null 2>&1; then
        echo "OK"
    else
        echo "FAILED"
    fi
done

echo ""
echo "=== 3. Internal HTTP & Centralized Syslog Services ==="
printf "HTTP GET http://web.corp.local     ... "
if wget -qO- http://web.corp.local >/dev/null 2>&1; then
    echo "OK"
else
    echo "FAILED"
fi

printf "Syslog Directory (/var/log/cisco)  ... "
if [ -d /var/log/cisco ] && [ -n "$(ls -A /var/log/cisco 2>/dev/null)" ]; then
    echo "OK ($(ls -1 /var/log/cisco | wc -l) log file(s) active)"
else
    echo "WARNING (No log files received yet)"
fi