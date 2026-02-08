# Jenkins Kubernetes Connectivity to Kafka Clusters

## Overview

The Kafka clusters are running in Vagrant VMs on an isolated libvirt network (192.168.50.0/24). Jenkins running in Kubernetes on a separate server (192.168.1.x network) accesses them through **port forwarding on the host machine**.

## Network Architecture

```
Jenkins K8s (192.168.49.2)
    ↓
Host Network (192.168.1.77)
    ↓ Port Forward
Libvirt Network (192.168.50.x)
    ↓
Kafka VMs
```

## Port Mapping

### Dev Cluster
| Broker | Internal IP | Host Port | Jenkins Bootstrap Address |
|--------|-------------|-----------|--------------------------|
| kafka-dev-1 | 192.168.50.11:9092 | 9091 | 192.168.1.77:9091 |
| kafka-dev-2 | 192.168.50.12:9092 | 9092 | 192.168.1.77:9092 |
| kafka-dev-3 | 192.168.50.13:9092 | 9093 | 192.168.1.77:9093 |

**Dev Bootstrap Servers**: `192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093`

### Prod Cluster
| Broker | Internal IP | Host Port | Jenkins Bootstrap Address |
|--------|-------------|-----------|--------------------------|
| kafka-prod-1 | 192.168.50.21:9092 | 9094 | 192.168.1.77:9094 |
| kafka-prod-2 | 192.168.50.22:9092 | 9095 | 192.168.1.77:9095 |
| kafka-prod-3 | 192.168.50.23:9092 | 9096 | 192.168.1.77:9096 |

**Prod Bootstrap Servers**: `192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096`

## Firewall Configuration

### Required Step: Open Ports

The host firewall blocks external access by default. Run this script to open the required ports:

```bash
cd /home/isra/Projects/VMs
./configure-firewall.sh
```

This will open ports 9091-9096 on the host firewall, allowing Jenkins to connect.

### Manual Firewall Configuration

If you prefer manual configuration:

**UFW (Ubuntu/Debian)**:
```bash
sudo ufw allow 9091:9096/tcp
```

**firewalld (RHEL/CentOS)**:
```bash
sudo firewall-cmd --permanent --add-port=9091-9096/tcp
sudo firewall-cmd --reload
```

**iptables**:
```bash
sudo iptables -I INPUT -p tcp --dport 9091:9096 -j ACCEPT
sudo netfilter-persistent save  # or save to /etc/iptables/rules.v4
```

## Testing Connectivity

### From Host Machine

Test dev cluster:
```bash
# From localhost (on the Kafka host)
kcat -L -b 127.0.0.1:9091,127.0.0.1:9092,127.0.0.1:9093

# From another machine on the network
kcat -L -b 192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093
```

Test prod cluster:
```bash
# From localhost (on the Kafka host)
kcat -L -b 127.0.0.1:9094,127.0.0.1:9095,127.0.0.1:9096

# From another machine on the network
kcat -L -b 192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096
```

**Important**: You cannot connect to `192.168.1.77:909x` from the host itself (hairpin NAT limitation). Always use `127.0.0.1:909x` for local testing.

### From Jenkins Pod

Install kcat or kafka tools in your Jenkins pod, then test:

```bash
# Dev cluster
kcat -L -b 192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093

# Prod cluster
kcat -L -b 192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096
```

### Using Java Client

```java
Properties props = new Properties();
props.put("bootstrap.servers", "192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093");
props.put("client.id", "jenkins-dev");
```

## Jenkins Configuration

### Environment-Specific Configuration

**Dev Environment** (in Jenkinsfile or Jenkins configuration):
```groovy
environment {
    KAFKA_BOOTSTRAP_SERVERS = '192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093'
    KAFKA_ENV = 'dev'
}
```

**Prod Environment**:
```groovy
environment {
    KAFKA_BOOTSTRAP_SERVERS = '192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096'
    KAFKA_ENV = 'prod'
}
```

### Example Pipeline Stage

```groovy
stage('Deploy to Kafka') {
    steps {
        script {
            def bootstrapServers = env.KAFKA_ENV == 'prod' 
                ? '192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096'
                : '192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093'
            
            sh """
                kafka-topics.sh --bootstrap-server ${bootstrapServers} --list
            """
        }
    }
}
```

## Troubleshooting

### Connection Refused

**Symptom**: `Connection refused` when connecting to `192.168.1.77:909x`

**Causes**:
1. Firewall blocking the ports
2. VMs not running
3. Kafka service not started

**Solutions**:
```bash
# 1. Check and configure firewall
./configure-firewall.sh

# 2. Check VMs are running
vagrant status

# 3. Check Kafka services
vagrant ssh kafka-dev-1 -c 'sudo rc-service kafka status'
```

### Connection Works on Host but Not from Jenkins

**Symptom**: `kcat` works on host but fails from Jenkins pod

**Causes**:
1. Network routing issue between K8s and host
2. Jenkins pod's network doesn't have route to host

**Solutions**:
```bash
# From Jenkins pod, test network connectivity
ping 192.168.1.77
telnet 192.168.1.77 9091
```

If ping works but telnet fails, it's a firewall issue on the host.

### Metadata Errors

**Symptom**: Connection succeeds but broker metadata shows wrong IPs

**Cause**: Kafka advertised.listeners misconfigured

**Verify Configuration**:
```bash
vagrant ssh kafka-dev-1 -c 'grep advertised.listeners /opt/kafka/kafka_2.13-3.6.1/config/kraft/server.properties'
```

Should show: `advertised.listeners=PLAINTEXT://192.168.1.77:9091`

## Security Considerations

### Current Setup
- **No authentication**: Kafka brokers accept all connections
- **No encryption**: Plain TCP communication
- **No authorization**: All clients have full access

### For Production Use

Consider adding:

1. **SASL Authentication**:
```properties
sasl.mechanism=PLAIN
sasl.enabled.mechanisms=PLAIN
security.protocol=SASL_PLAINTEXT
```

2. **SSL/TLS Encryption**:
```properties
security.protocol=SSL
ssl.keystore.location=/path/to/keystore
ssl.keystore.password=...
```

3. **ACLs**:
```bash
kafka-acls.sh --bootstrap-server ... --add \
  --allow-principal User:jenkins \
  --operation Read --topic 'jenkins-*'
```

## DNS Alternative (Optional)

Instead of using IP addresses, you can set up DNS entries:

**On Jenkins server** (`/etc/hosts` or DNS server):
```
192.168.1.77  kafka-dev kafka-prod
```

Then use:
- Dev: `kafka-dev:9091,kafka-dev:9092,kafka-dev:9093`
- Prod: `kafka-prod:9094,kafka-prod:9095,kafka-prod:9096`

## Performance Tuning

### Network Latency
Since traffic goes through port forwarding, there's minimal overhead (<1ms). For high-throughput scenarios, consider:

1. Increasing batch sizes in producers
2. Tuning `linger.ms` for better batching
3. Using compression (`compression.type=snappy`)

### Connection Pooling
Reuse Kafka clients in Jenkins:
```groovy
@Singleton
class KafkaClientFactory {
    private static KafkaProducer producer
    
    static KafkaProducer getProducer(String bootstrapServers) {
        if (producer == null) {
            producer = new KafkaProducer(...)
        }
        return producer
    }
}
```

## Monitoring

### Check Cluster Health
```bash
# Dev cluster (from another host)
kcat -L -b 192.168.1.77:9091

# From Kafka host itself (use localhost)
kcat -L -b 127.0.0.1:9091

# Prod cluster (from another host)
kcat -L -b 192.168.1.77:9094
```

### List Topics
```bash
# Dev
vagrant ssh kafka-dev-1 -c 'cd /opt/kafka/kafka_2.13-3.6.1 && bin/kafka-topics.sh --bootstrap-server 192.168.50.11:9092 --list'

# Prod
vagrant ssh kafka-prod-1 -c 'cd /opt/kafka/kafka_2.13-3.6.1 && bin/kafka-topics.sh --bootstrap-server 192.168.50.21:9092 --list'
```

## Summary

**Key Points**:
1. Kafka brokers advertise `192.168.1.77:909x` (host IP)
2. Port forwarding is automatically configured by Vagrant
3. **Use `127.0.0.1` when testing from the Kafka host, `192.168.1.77` from other machines**
4. Jenkins uses host IP (192.168.1.77) with ports 9091-9096
5. No changes needed when VMs restart (static IPs and persistent port forwards)

**Next Steps**:
1. Run `./configure-firewall.sh` to open ports
2. Test connectivity from Jenkins pod
3. Configure Jenkins pipelines with bootstrap servers
4. Deploy and test your applications
