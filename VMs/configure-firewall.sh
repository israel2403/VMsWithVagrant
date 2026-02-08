#!/bin/bash

# Script to open Kafka forwarded ports in the firewall
# This allows Jenkins K8s cluster to access the Kafka brokers

PORTS="9091 9092 9093 9094 9095 9096"

echo "=== Configuring firewall for Kafka access ==="
echo "Opening ports: $PORTS"
echo ""

# Detect firewall type
if command -v ufw &> /dev/null; then
    echo "Using UFW firewall..."
    for port in $PORTS; do
        echo "Opening port $port..."
        sudo ufw allow $port/tcp
    done
    echo ""
    echo "Checking UFW status..."
    sudo ufw status
    
elif command -v firewall-cmd &> /dev/null && systemctl is-active firewalld &> /dev/null; then
    echo "Using firewalld..."
    for port in $PORTS; do
        echo "Opening port $port..."
        sudo firewall-cmd --permanent --add-port=$port/tcp
    done
    sudo firewall-cmd --reload
    echo ""
    echo "Checking firewalld status..."
    sudo firewall-cmd --list-ports
    
elif command -v iptables &> /dev/null; then
    echo "Using iptables directly..."
    for port in $PORTS; do
        echo "Opening port $port..."
        sudo iptables -I INPUT -p tcp --dport $port -j ACCEPT
    done
    # Try to save rules (distribution-specific)
    if command -v netfilter-persistent &> /dev/null; then
        sudo netfilter-persistent save
    elif command -v iptables-save &> /dev/null; then
        sudo iptables-save | sudo tee /etc/iptables/rules.v4 > /dev/null
    fi
    echo ""
    echo "Current iptables rules:"
    sudo iptables -L INPUT -n | grep -E "tcp dpt:(909[0-9])"
    
else
    echo "ERROR: No firewall detected or not running"
    exit 1
fi

echo ""
echo "=== Firewall configuration complete ==="
echo ""
echo "Test connectivity from Jenkins with:"
echo "  kcat -L -b 192.168.1.79:9091,192.168.1.79:9092,192.168.1.79:9093"
