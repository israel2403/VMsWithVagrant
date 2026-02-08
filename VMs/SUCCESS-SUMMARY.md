# ✅ Kafka Multi-Broker Setup - SUCCESS!

## Status: ALL 6 VMs RUNNING

```
kafka-dev-1     running (libvirt)  ✅
kafka-dev-2     running (libvirt)  ✅  
kafka-dev-3     running (libvirt)  ✅
kafka-prod-1    running (libvirt)  ✅
kafka-prod-2    running (libvirt)  ✅
kafka-prod-3    running (libvirt)  ✅
```

## Cluster Configuration

### Development Cluster
- **Nodes**: 3 brokers
- **IPs**: 
  - kafka-dev-1: 192.168.50.11:9092
  - kafka-dev-2: 192.168.50.12:9092
  - kafka-dev-3: 192.168.50.13:9092
- **Bootstrap Servers**: `192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092`
- **Cluster ID**: `Nv1oNOfsSziPm5aDjpRTxg`
- **Replication Factor**: 3
- **Min In-Sync Replicas**: 2

### Production Cluster
- **Nodes**: 3 brokers
- **IPs**:
  - kafka-prod-1: 192.168.50.21:9092
  - kafka-prod-2: 192.168.50.22:9092
  - kafka-prod-3: 192.168.50.23:9092
- **Bootstrap Servers**: `192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092`
- **Cluster ID**: `9ZiwT0fbRfyUUidryAyUZg`
- **Replication Factor**: 3
- **Min In-Sync Replicas**: 2

## Network Configuration

- **Network Type**: Libvirt private network
- **Network Name**: kafka-dev-network (shared by all VMs)
- **Subnet**: 192.168.50.0/24
- **Accessible from**: Host machine and other VMs on the same network

## Testing the Clusters

### Dev Cluster

```bash
# List topics
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server 192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092"

# Create a topic
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --create --topic my-topic --bootstrap-server 192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092 --partitions 3 --replication-factor 3"

# Describe topic (see replica distribution)
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --describe --topic my-topic --bootstrap-server 192.168.50.11:9092"

# Produce messages
vagrant ssh kafka-dev-1 -c "echo 'test message' | /opt/kafka/kafka_2.13-3.6.1/bin/kafka-console-producer.sh --topic my-topic --bootstrap-server 192.168.50.11:9092"

# Consume messages
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-console-consumer.sh --topic my-topic --from-beginning --bootstrap-server 192.168.50.11:9092 --max-messages 1"
```

### Prod Cluster

```bash
# List topics
vagrant ssh kafka-prod-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server 192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092"

# Create a topic
vagrant ssh kafka-prod-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --create --topic my-prod-topic --bootstrap-server 192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092 --partitions 3 --replication-factor 3"

# Describe topic
vagrant ssh kafka-prod-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --describe --topic my-prod-topic --bootstrap-server 192.168.50.21:9092"
```

## Accessing from Host Machine

Since the VMs use libvirt private networking, you can access them from your host using port forwarding:

- **Dev cluster**:
  - kafka-dev-1: localhost:9091
  - kafka-dev-2: localhost:9092
  - kafka-dev-3: localhost:9093

- **Prod cluster**:
  - kafka-prod-1: localhost:9094
  - kafka-prod-2: localhost:9095
  - kafka-prod-3: localhost:9096

Example from host:
```bash
# Install kafkacat if not already installed
sudo apt-get install -y kafkacat

# List brokers (via port forwarding)
kafkacat -b localhost:9091 -L
```

## Connecting from Jenkins K8s

### Option 1: Use Host IP with Port Forwarding

Your Jenkins pods can connect to your host machine's IP on the forwarded ports:

```groovy
environment {
    KAFKA_DEV_BROKERS = 'YOUR_HOST_IP:9091,YOUR_HOST_IP:9092,YOUR_HOST_IP:9093'
    KAFKA_PROD_BROKERS = 'YOUR_HOST_IP:9094,YOUR_HOST_IP:9095,YOUR_HOST_IP:9096'
}
```

Get your host IP:
```bash
ip addr show eno1 | grep "inet " | awk '{print $2}' | cut -d/ -f1
```

### Option 2: Set up Network Routing (Advanced)

If your Jenkins K8s cluster needs direct access to the 192.168.50.0/24 network, you'll need to set up routing rules.

## VM Management

### Start/Stop VMs

```bash
# Start all VMs
vagrant up

# Start specific environment
vagrant up kafka-dev-1 kafka-dev-2 kafka-dev-3
vagrant up kafka-prod-1 kafka-prod-2 kafka-prod-3

# Stop all VMs
vagrant halt

# Stop specific environment
vagrant halt kafka-dev-1 kafka-dev-2 kafka-dev-3

# Destroy VMs (delete everything)
vagrant destroy -f

# Check status
vagrant status
```

### SSH into VMs

```bash
# SSH into any VM
vagrant ssh kafka-dev-1
vagrant ssh kafka-prod-2

# Run a command without interactive SSH
vagrant ssh kafka-dev-1 -c "ps aux | grep kafka"
```

### Check Kafka Logs

```bash
# View Kafka logs
vagrant ssh kafka-dev-1 -c "sudo tail -f /var/log/kafka/kafka.log"

# Check Kafka service status
vagrant ssh kafka-dev-1 -c "sudo rc-service kafka status"

# Restart Kafka
vagrant ssh kafka-dev-1 -c "sudo rc-service kafka restart"
```

## High Availability Testing

### Test Broker Failure

```bash
# Stop one broker
vagrant halt kafka-dev-2

# Cluster should still work (2/3 quorum maintained)
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server 192.168.50.11:9092,192.168.50.13:9092"

# Restart the broker
vagrant up kafka-dev-2

# Verify it rejoined the cluster
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-broker-api-versions.sh --bootstrap-server 192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092 | grep 'kafka-dev-2'"
```

## Key Features Implemented

✅ **Multi-Broker Clusters**: 3 brokers per environment  
✅ **High Availability**: Survives 1 broker failure per cluster  
✅ **Data Replication**: RF=3, data replicated across all brokers  
✅ **KRaft Mode**: No Zookeeper required  
✅ **Fault Tolerance**: Min in-sync replicas = 2  
✅ **Separate Environments**: Independent dev and prod clusters  
✅ **Automatic Failover**: Leader election via KRaft consensus  
✅ **Alpine Linux**: Lightweight (2GB RAM per broker)  
✅ **Libvirt/KVM**: Native Linux virtualization  

## Technical Details

- **Kafka Version**: 3.6.1
- **Java Version**: OpenJDK 17
- **OS**: Alpine Linux 3.18
- **Init System**: OpenRC
- **Virtualization**: Libvirt (KVM)
- **Provisioning**: Vagrant
- **Controller Mode**: KRaft (combined broker+controller)

## Files in This Directory

- `Vagrantfile` - VM definitions
- `provision-kafka.sh` - Kafka installation script
- `README.md` - Project documentation
- `ARCHITECTURE.md` - Detailed architecture information
- `setup-instructions.md` - Setup guide
- `jenkins-kafka-client-example.groovy` - Jenkins pipeline example
- `KVM-vs-VIRTUALBOX.md` - Virtualization comparison
- `FIXES-APPLIED.md` - Issues fixed during setup
- `setup-libvirt.sh` - Libvirt installation script
- `SUCCESS-SUMMARY.md` - This file

## What's Next?

1. **Update IPs in documentation**: Replace references to 192.168.1.x with 192.168.50.x
2. **Configure Jenkins**: Update pipelines to use the correct bootstrap servers
3. **Set up monitoring**: Consider adding Prometheus/Grafana
4. **Implement security**: Add SASL/SSL for production
5. **Backup strategy**: Set up regular snapshots or backups

## Troubleshooting

If you encounter issues, check:

1. **VM Status**: `vagrant status`
2. **Libvirt VMs**: `virsh list --all`
3. **Kafka Logs**: `vagrant ssh kafka-dev-1 -c "sudo tail -100 /var/log/kafka/kafka.log"`
4. **Network**: `virsh net-list --all`
5. **Connectivity**: Try creating a simple topic

## Congratulations! 🎉

You now have a fully functional multi-broker Kafka infrastructure with:
- 6 VMs running
- 2 separate 3-broker clusters (dev + prod)
- KRaft mode (no Zookeeper!)
- High availability and data replication
- Ready for Jenkins CI/CD integration

Everything is working as expected!
