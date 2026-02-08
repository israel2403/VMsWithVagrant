# Kafka Virtual Machines for Jenkins CI/CD

This project provides two Alpine Linux virtual machines running Apache Kafka in KRaft mode (without Zookeeper) for development and production environments. The VMs are accessible from your Jenkins K8s cluster on the same LAN.

## Architecture

```
┌─────────────────────────────────────────────────────┐
│              Your LAN (192.168.1.0/24)              │
├─────────────────────────────────────────────────────┤
│                                                     │
│  ┌──────────────────┐    ┌──────────────────┐    │
│  │  Kubernetes      │    │   Host Machine   │    │
│  │  Cluster         │    │  (192.168.1.77)  │    │
│  │                  │    │                  │    │
│  │  ┌────────────┐  │    │  ┌────────────┐ │    │
│  │  │  Jenkins   │──┼────┼─►│ VirtualBox │ │    │
│  │  │  (dev env) │  │    │  └────┬───────┘ │    │
│  │  │  (prod env)│  │    │       │         │    │
│  │  └────────────┘  │    │       │         │    │
│  └──────────────────┘    │  ┌────▼────────┐│    │
│                          │  │ kafka-dev   ││    │
│                          │  │ Alpine 3.18 ││    │
│  kafka-dev.local ────────┼─►│ 192.168.1.100│    │
│  :9092                   │  │ Kafka KRaft││    │
│                          │  └─────────────┘│    │
│                          │                  │    │
│                          │  ┌─────────────┐│    │
│                          │  │ kafka-prod  ││    │
│  kafka-prod.local ───────┼─►│ Alpine 3.18 ││    │
│  :9092                   │  │ 192.168.1.101│    │
│                          │  │ Kafka KRaft││    │
│                          │  └─────────────┘│    │
│                          └──────────────────┘    │
└─────────────────────────────────────────────────────┘
```

## Features

- ✅ **Alpine Linux 3.18**: Lightweight and secure
- ✅ **Apache Kafka 3.6.1**: Latest stable version
- ✅ **KRaft Mode**: No Zookeeper dependency
- ✅ **Multi-Broker Clusters**: 3 brokers per environment for high availability
- ✅ **Replication Factor 3**: Data replicated across all brokers
- ✅ **Separate Environments**: Dev and Prod clusters (2GB RAM per broker)
- ✅ **LAN Accessible**: All VMs accessible via bridged network
- ✅ **DNS Ready**: Hostnames for easy Jenkins integration
- ✅ **Auto-provisioning**: Fully automated setup via Vagrant

## Quick Start

### 1. Install Prerequisites

```bash
# Run the installation script
./install-prerequisites.sh
```

Or manually:
```bash
# Install VirtualBox
sudo apt-get update
sudo apt-get install -y virtualbox-7.0

# Install Vagrant
sudo apt-get install -y vagrant
```

### 2. Start the VMs

```bash
# Start all VMs (6 total: 3 dev + 3 prod)
vagrant up

# Or start by environment
vagrant up kafka-dev-1 kafka-dev-2 kafka-dev-3
vagrant up kafka-prod-1 kafka-prod-2 kafka-prod-3

# Or start individual brokers
vagrant up kafka-dev-1
```

### 3. Verify Installation

```bash
# Check VM status
vagrant status

# SSH into a dev broker
vagrant ssh kafka-dev-1

# Inside the VM, check Kafka
ps aux | grep kafka

# List topics (use all bootstrap servers)
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh \
  --list \
  --bootstrap-server 192.168.1.100:9092,192.168.1.101:9092,192.168.1.102:9092
```

### 4. Test from Host

```bash
# Install kafkacat
sudo apt-get install -y kafkacat

# List dev cluster metadata
kafkacat -b 192.168.1.100:9092,192.168.1.101:9092,192.168.1.102:9092 -L

# List prod cluster metadata
kafkacat -b 192.168.1.110:9092,192.168.1.111:9092,192.168.1.112:9092 -L
```

## VM Details

### Development Cluster (3 brokers)
| Hostname | IP Address | Kafka Port | Controller Port | RAM | CPUs |
|----------|------------|------------|----------------|-----|------|
| kafka-dev-1 | 192.168.1.100 | 9092 | 9093 | 2GB | 2 |
| kafka-dev-2 | 192.168.1.101 | 9092 | 9093 | 2GB | 2 |
| kafka-dev-3 | 192.168.1.102 | 9092 | 9093 | 2GB | 2 |

### Production Cluster (3 brokers)
| Hostname | IP Address | Kafka Port | Controller Port | RAM | CPUs |
|----------|------------|------------|----------------|-----|------|
| kafka-prod-1 | 192.168.1.110 | 9092 | 9093 | 2GB | 2 |
| kafka-prod-2 | 192.168.1.111 | 9092 | 9093 | 2GB | 2 |
| kafka-prod-3 | 192.168.1.112 | 9092 | 9093 | 2GB | 2 |

**Bootstrap Servers:**
- Dev: `192.168.1.100:9092,192.168.1.101:9092,192.168.1.102:9092`
- Prod: `192.168.1.110:9092,192.168.1.111:9092,192.168.1.112:9092`

## Jenkins Integration

See `setup-instructions.md` for detailed Jenkins configuration, including:
- DNS setup options (CoreDNS, /etc/hosts, DNS server)
- Example Jenkins pipelines
- Pod templates for Kafka tools
- Deployment examples

### Quick DNS Setup for Jenkins

Add to your K8s CoreDNS ConfigMap:
```yaml
hosts {
  192.168.1.100 kafka-dev-1.local kafka-dev.local
  192.168.1.101 kafka-dev-2.local
  192.168.1.102 kafka-dev-3.local
  192.168.1.110 kafka-prod-1.local kafka-prod.local
  192.168.1.111 kafka-prod-2.local
  192.168.1.112 kafka-prod-3.local
  fallthrough
}
```

**Note:** Use comma-separated bootstrap servers in your clients:
- Dev: `kafka-dev-1.local:9092,kafka-dev-2.local:9092,kafka-dev-3.local:9092`
- Prod: `kafka-prod-1.local:9092,kafka-prod-2.local:9092,kafka-prod-3.local:9092`

## File Structure

```
.
├── Vagrantfile                          # VM definitions
├── provision-kafka.sh                   # Kafka installation script
├── setup-instructions.md                # Detailed setup guide
├── jenkins-kafka-client-example.groovy  # Example Jenkins pipeline
├── install-prerequisites.sh             # Prerequisites installer
└── README.md                            # This file
```

## Kafka Management

### Common Commands

```bash
# SSH into VM
vagrant ssh kafka-dev-1

# Define bootstrap servers for convenience
DEV_BOOTSTRAP="192.168.1.100:9092,192.168.1.101:9092,192.168.1.102:9092"

# Inside VM - List topics
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh \
  --list \
  --bootstrap-server $DEV_BOOTSTRAP

# Create topic with replication
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh \
  --create \
  --topic my-topic \
  --bootstrap-server $DEV_BOOTSTRAP \
  --partitions 3 \
  --replication-factor 3

# Describe topic (shows replica distribution)
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh \
  --describe \
  --topic my-topic \
  --bootstrap-server $DEV_BOOTSTRAP

# Produce messages
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-console-producer.sh \
  --topic my-topic \
  --bootstrap-server $DEV_BOOTSTRAP

# Consume messages
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-console-consumer.sh \
  --topic my-topic \
  --from-beginning \
  --bootstrap-server $DEV_BOOTSTRAP
```

### VM Management

```bash
vagrant status      # Check all VM status
vagrant halt        # Stop all VMs
vagrant halt kafka-dev-1 kafka-dev-2 kafka-dev-3  # Stop dev cluster
vagrant reload      # Restart all VMs
vagrant provision   # Re-run provisioning on all VMs
vagrant destroy     # Delete all VMs
vagrant ssh kafka-dev-1  # SSH into specific broker
```

## Customization

### Change IP Addresses

Edit `Vagrantfile`:
```ruby
dev.vm.network "public_network", bridge: "eno1", ip: "YOUR_NEW_IP"
```

### Change Kafka Version

Edit `provision-kafka.sh`:
```bash
KAFKA_VERSION="3.7.0"  # Update to desired version
```

### Adjust VM Resources

Edit `Vagrantfile`:
```ruby
vb.memory = "4096"  # RAM in MB
vb.cpus = 4         # Number of CPUs
```

## Troubleshooting

### VMs won't start
```bash
# Check VirtualBox is installed
vboxmanage --version

# Check Vagrant is installed
vagrant --version

# Check for conflicting VMs
vboxmanage list vms
```

### Kafka not responding
```bash
vagrant ssh kafka-dev-1
sudo tail -f /var/log/kafka/kafka.log
sudo rc-service kafka status
sudo rc-service kafka restart
```

### Network connectivity issues
```bash
# From host - check VMs are reachable
ping 192.168.1.100
ping 192.168.1.101
ping 192.168.1.102

# From Jenkins pod - test DNS
kubectl exec -it <jenkins-pod> -- nslookup kafka-dev-1.local

# From Jenkins pod - test connectivity to all brokers
kubectl exec -it <jenkins-pod> -- telnet kafka-dev-1.local 9092
kubectl exec -it <jenkins-pod> -- telnet kafka-dev-2.local 9092
kubectl exec -it <jenkins-pod> -- telnet kafka-dev-3.local 9092
```

## Security Notes

**⚠️ These VMs are configured for development purposes:**

For production use, implement:
- Kafka SASL/SSL authentication
- Network firewall rules
- TLS encryption
- Proper monitoring and alerting
- Regular backups
- Access control lists (ACLs)

## Resources

- [Apache Kafka Documentation](https://kafka.apache.org/documentation/)
- [KRaft Mode Overview](https://kafka.apache.org/documentation/#kraft)
- [Vagrant Documentation](https://www.vagrantup.com/docs)
- [Alpine Linux](https://alpinelinux.org/)

## License

This project is provided as-is for educational and development purposes.

## Support

For detailed setup instructions, see `setup-instructions.md`.
For Jenkins integration examples, see `jenkins-kafka-client-example.groovy`.
