# Kafka Multi-Broker Quick Reference

## ✅ Current Status: 6 VMs Running

- 3 Dev brokers: kafka-dev-{1,2,3}
- 3 Prod brokers: kafka-prod-{1,2,3}

## 🔗 Bootstrap Servers

```bash
# Development
192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092

# Production  
192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092
```

## 🚀 Quick Commands

### VM Management
```bash
vagrant status                              # Check all VMs
vagrant up                                  # Start all VMs
vagrant halt                                # Stop all VMs
vagrant ssh kafka-dev-1                     # SSH into VM
```

### Kafka Operations (from inside VM)
```bash
# Set bootstrap servers variable
BOOTSTRAP="192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092"

# List topics
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server $BOOTSTRAP

# Create topic with replication
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --create --topic my-topic --bootstrap-server $BOOTSTRAP --partitions 3 --replication-factor 3

# Describe topic
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --describe --topic my-topic --bootstrap-server $BOOTSTRAP

# Produce messages
echo "test message" | /opt/kafka/kafka_2.13-3.6.1/bin/kafka-console-producer.sh --topic my-topic --bootstrap-server $BOOTSTRAP

# Consume messages
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-console-consumer.sh --topic my-topic --from-beginning --bootstrap-server $BOOTSTRAP --max-messages 5
```

### Quick Tests (from host)
```bash
# Test dev cluster
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server 192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092"

# Test prod cluster
vagrant ssh kafka-prod-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server 192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092"

# Check Kafka logs
vagrant ssh kafka-dev-1 -c "sudo tail -50 /var/log/kafka/kafka.log"

# Check Kafka service status
vagrant ssh kafka-dev-1 -c "sudo rc-service kafka status"

# Restart Kafka service
vagrant ssh kafka-dev-1 -c "sudo rc-service kafka restart"
```

## 📊 Cluster Health Check
```bash
# Check all brokers are reachable
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-broker-api-versions.sh --bootstrap-server 192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092"

# List consumer groups
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-consumer-groups.sh --bootstrap-server 192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092 --list"

# Check under-replicated partitions
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --bootstrap-server 192.168.50.11:9092 --describe --under-replicated-partitions"
```

## 🔧 Troubleshooting
```bash
# VM not starting?
vagrant up kafka-dev-1 --debug

# Kafka not responding?
vagrant ssh kafka-dev-1 -c "ps aux | grep kafka"
vagrant ssh kafka-dev-1 -c "sudo tail -100 /var/log/kafka/kafka.log"

# Network issues?
virsh net-list --all
vagrant ssh kafka-dev-1 -c "ping -c 3 192.168.50.12"

# Reset everything
vagrant destroy -f && vagrant up
```

## 📁 Important Paths (inside VM)
```
/opt/kafka/kafka_2.13-3.6.1/          # Kafka installation
/opt/kafka/kafka_2.13-3.6.1/bin/      # Kafka scripts
/opt/kafka/kafka_2.13-3.6.1/config/   # Configuration files
/opt/kafka/kafka_2.13-3.6.1/data/     # Kafka data
/var/log/kafka/kafka.log               # Kafka logs
/etc/init.d/kafka                      # Kafka service script
```

## 💾 Backup/Snapshot
```bash
# Create VM snapshot
virsh snapshot-create-as VMs_kafka-dev-1 snapshot1 "Before upgrade"

# List snapshots
virsh snapshot-list VMs_kafka-dev-1

# Restore snapshot
virsh snapshot-revert VMs_kafka-dev-1 snapshot1
```

## 🌐 Access from Host
```
localhost:9091  → kafka-dev-1
localhost:9092  → kafka-dev-2
localhost:9093  → kafka-dev-3
localhost:9094  → kafka-prod-1
localhost:9095  → kafka-prod-2
localhost:9096  → kafka-prod-3
```

## 🔗 Jenkins Connection

Use your host IP (find with: `ip addr show eno1 | grep "inet "`):

```groovy
KAFKA_DEV = 'HOST_IP:9091,HOST_IP:9092,HOST_IP:9093'
KAFKA_PROD = 'HOST_IP:9094,HOST_IP:9095,HOST_IP:9096'
```

## ⚡ Daily Workflow
```bash
# Morning: Start VMs
vagrant up

# Work with Kafka
vagrant ssh kafka-dev-1

# Evening: Stop VMs to save resources
vagrant halt
```

## 🆘 Emergency Commands
```bash
# Force stop VM
virsh destroy VMs_kafka-dev-1

# Force start VM
virsh start VMs_kafka-dev-1

# Remove stuck VM
virsh undefine VMs_kafka-dev-1 --remove-all-storage

# Recreate VM
vagrant up kafka-dev-1 --provider=libvirt
```

## 📚 Documentation Files
- `README.md` - Main documentation
- `SUCCESS-SUMMARY.md` - Detailed setup summary  
- `ARCHITECTURE.md` - Architecture deep dive
- `setup-instructions.md` - Installation guide
- `QUICK-REFERENCE.md` - This file

---
**Pro Tip**: Bookmark this file for daily operations!
