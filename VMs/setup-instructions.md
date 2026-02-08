# Kafka VMs Setup Instructions

## Prerequisites Installation

### 1. Install VirtualBox (Oracle VM)
```bash
# Add Oracle VirtualBox repository
wget -O- https://www.virtualbox.org/download/oracle_vbox_2016.asc | sudo gpg --dearmor --yes --output /usr/share/keyrings/oracle-virtualbox-2016.gpg
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/oracle-virtualbox-2016.gpg] https://download.virtualbox.org/virtualbox/debian $(lsb_release -cs) contrib" | sudo tee /etc/apt/sources.list.d/virtualbox.list

# Update and install
sudo apt-get update
sudo apt-get install -y virtualbox-7.0
```

### 2. Install Vagrant
```bash
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt-get update
sudo apt-get install -y vagrant
```

## VM Setup

### 1. Start the VMs
```bash
cd /home/isra/Projects/VMs

# Start both VMs
vagrant up

# Or start individually
vagrant up kafka-dev
vagrant up kafka-prod
```

### 2. Access the VMs
```bash
# SSH into dev VM
vagrant ssh kafka-dev

# SSH into prod VM
vagrant ssh kafka-prod
```

### 3. Verify Kafka is Running
```bash
# Inside the VM
ps aux | grep kafka
sudo rc-service kafka status

# Check Kafka logs
tail -f /var/log/kafka/kafka.log
```

## Network Configuration

### VM IP Addresses

**Development Cluster:**
- kafka-dev-1: 192.168.1.100:9092
- kafka-dev-2: 192.168.1.101:9092
- kafka-dev-3: 192.168.1.102:9092

**Production Cluster:**
- kafka-prod-1: 192.168.1.110:9092
- kafka-prod-2: 192.168.1.111:9092
- kafka-prod-3: 192.168.1.112:9092

**Bootstrap Servers:**
- Dev: `192.168.1.100:9092,192.168.1.101:9092,192.168.1.102:9092`
- Prod: `192.168.1.110:9092,192.168.1.111:9092,192.168.1.112:9092`

### DNS Configuration for Jenkins

#### Option 1: DNS Server (Recommended for production)
Add these entries to your DNS server:
```
kafka-dev-1.local    IN A  192.168.1.100
kafka-dev-2.local    IN A  192.168.1.101
kafka-dev-3.local    IN A  192.168.1.102
kafka-prod-1.local   IN A  192.168.1.110
kafka-prod-2.local   IN A  192.168.1.111
kafka-prod-3.local   IN A  192.168.1.112

# Optional aliases
kafka-dev.local      IN A  192.168.1.100
kafka-prod.local     IN A  192.168.1.110
```

#### Option 2: Jenkins Pod /etc/hosts (Quick solution)
Add to Jenkins pod ConfigMap or deployment:
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: jenkins-hosts
  namespace: <jenkins-namespace>
data:
  hosts: |
    192.168.1.100 kafka-dev-1.local kafka-dev.local
    192.168.1.101 kafka-dev-2.local
    192.168.1.102 kafka-dev-3.local
    192.168.1.110 kafka-prod-1.local kafka-prod.local
    192.168.1.111 kafka-prod-2.local
    192.168.1.112 kafka-prod-3.local
```

Mount in Jenkins deployment:
```yaml
volumeMounts:
  - name: hosts
    mountPath: /etc/hosts-custom
volumes:
  - name: hosts
    configMap:
      name: jenkins-hosts
```

#### Option 3: CoreDNS ConfigMap
Edit CoreDNS ConfigMap in your K8s cluster:
```bash
kubectl edit configmap coredns -n kube-system
```

Add custom hosts:
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: coredns
  namespace: kube-system
data:
  Corefile: |
    .:53 {
        errors
        health
        kubernetes cluster.local in-addr.arpa ip6.arpa {
          pods insecure
          fallthrough in-addr.arpa ip6.arpa
        }
        hosts {
          192.168.1.100 kafka-dev-1.local kafka-dev.local
          192.168.1.101 kafka-dev-2.local
          192.168.1.102 kafka-dev-3.local
          192.168.1.110 kafka-prod-1.local kafka-prod.local
          192.168.1.111 kafka-prod-2.local
          192.168.1.112 kafka-prod-3.local
          fallthrough
        }
        prometheus :9153
        forward . /etc/resolv.conf
        cache 30
        loop
        reload
        loadbalance
    }
```

## Jenkins Pipeline Configuration

### Example Jenkinsfile for Kafka Deployments

```groovy
pipeline {
    agent any
    
    parameters {
        choice(name: 'ENVIRONMENT', choices: ['dev', 'prod'], description: 'Target environment')
    }
    
    environment {
        KAFKA_DEV_BROKERS = 'kafka-dev-1.local:9092,kafka-dev-2.local:9092,kafka-dev-3.local:9092'
        KAFKA_PROD_BROKERS = 'kafka-prod-1.local:9092,kafka-prod-2.local:9092,kafka-prod-3.local:9092'
    }
    
    stages {
        stage('Select Kafka Brokers') {
            steps {
                script {
                    if (params.ENVIRONMENT == 'dev') {
                        env.KAFKA_BROKERS = env.KAFKA_DEV_BROKERS
                        env.KAFKA_HOST = 'kafka-dev-1.local'  // First broker for testing
                    } else {
                        env.KAFKA_BROKERS = env.KAFKA_PROD_BROKERS
                        env.KAFKA_HOST = 'kafka-prod-1.local'
                    }
                }
            }
        }
        
        stage('Test Connectivity') {
            steps {
                sh """
                    echo "Testing connection to ${env.KAFKA_HOST}..."
                    nc -zv ${env.KAFKA_HOST} 9092 || echo "Warning: Cannot connect to Kafka"
                """
            }
        }
        
        stage('Deploy to Kafka') {
            steps {
                sh """
                    # Your deployment commands here
                    # Example: Create topic, produce messages, etc.
                    echo "Deploying to ${env.KAFKA_BROKERS}"
                """
            }
        }
    }
}
```

## Testing Kafka Connection

### From Host Machine
```bash
# Install kafkacat (kcat)
sudo apt-get install -y kafkacat

# Test dev cluster (shows all 3 brokers)
kafkacat -b 192.168.1.100:9092,192.168.1.101:9092,192.168.1.102:9092 -L

# Test prod cluster
kafkacat -b 192.168.1.110:9092,192.168.1.111:9092,192.168.1.112:9092 -L
```

### From Jenkins Pod
```bash
# Get into Jenkins pod
kubectl exec -it <jenkins-pod-name> -n <namespace> -- bash

# Test DNS resolution for all brokers
nslookup kafka-dev-1.local
nslookup kafka-dev-2.local
nslookup kafka-dev-3.local

# Test Kafka connectivity to first broker
telnet kafka-dev-1.local 9092
```

## VM Management Commands

```bash
# Check VM status
vagrant status

# Stop VMs
vagrant halt

# Restart VMs
vagrant reload

# Destroy VMs (careful!)
vagrant destroy

# Reprovision VMs (run provisioning script again)
vagrant provision
```

## Kafka Management Commands

```bash
# SSH into VM
vagrant ssh kafka-dev-1

# Define bootstrap servers
BOOTSTRAP="192.168.1.100:9092,192.168.1.101:9092,192.168.1.102:9092"

# List topics
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server $BOOTSTRAP

# Create topic with replication factor 3
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh \
  --create \
  --topic my-topic \
  --bootstrap-server $BOOTSTRAP \
  --partitions 3 \
  --replication-factor 3

# Describe topic (shows replica distribution across brokers)
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --describe --topic my-topic --bootstrap-server $BOOTSTRAP

# Produce messages
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-console-producer.sh --topic my-topic --bootstrap-server $BOOTSTRAP

# Consume messages
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-console-consumer.sh --topic my-topic --from-beginning --bootstrap-server $BOOTSTRAP
```

## Troubleshooting

### Kafka not starting
```bash
vagrant ssh kafka-dev-1
sudo tail -f /var/log/kafka/kafka.log

# Check all brokers are running
vagrant ssh kafka-dev-1 -c "ps aux | grep kafka"
vagrant ssh kafka-dev-2 -c "ps aux | grep kafka"
vagrant ssh kafka-dev-3 -c "ps aux | grep kafka"
```

### Network connectivity issues
```bash
# Check if VMs can reach network
vagrant ssh kafka-dev-1
ping 8.8.8.8
ping 192.168.1.254

# Check all brokers can reach each other
vagrant ssh kafka-dev-1 -c "ping -c 2 192.168.1.101"
vagrant ssh kafka-dev-1 -c "ping -c 2 192.168.1.102"

# Check firewall rules on host
sudo iptables -L
```

### DNS resolution issues from Jenkins
```bash
# From Jenkins pod - test all brokers
kubectl exec -it <jenkins-pod> -- nslookup kafka-dev-1.local
kubectl exec -it <jenkins-pod> -- nslookup kafka-dev-2.local
kubectl exec -it <jenkins-pod> -- nslookup kafka-dev-3.local
kubectl exec -it <jenkins-pod> -- cat /etc/resolv.conf
```

## Security Considerations (Production)

For production, consider:
1. Enable Kafka SASL/SSL authentication
2. Configure firewall rules on the VMs
3. Use static DHCP reservations instead of fixed IPs
4. Implement proper monitoring (Prometheus/Grafana)
5. Set up log aggregation
6. Configure backup strategies for Kafka data

## Customization

### Change IP Addresses
Edit the `Vagrantfile` and modify:
```ruby
dev.vm.network "public_network", bridge: "eno1", ip: "YOUR_IP"
```

### Change Kafka Version
Edit `provision-kafka.sh` and modify:
```bash
KAFKA_VERSION="3.6.1"  # Change to desired version
```

### Adjust Resources
Edit the `Vagrantfile`:
```ruby
vb.memory = "4096"  # RAM in MB
vb.cpus = 4         # Number of CPUs
```
