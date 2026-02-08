# Jenkins Kafka Connection - Quick Reference

## 🔥 Critical First Step

**Open firewall ports** (required for Jenkins to connect):

```bash
cd /home/isra/Projects/VMs
./configure-firewall.sh
```

## 📋 Connection Details

### Dev Cluster
```
Bootstrap Servers: 192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093
```

### Prod Cluster
```
Bootstrap Servers: 192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096
```

## ✅ Test Connection

From host:
```bash
kcat -L -b 127.0.0.1:9091        # Dev (use localhost on Kafka host)
kcat -L -b 127.0.0.1:9094        # Prod (use localhost on Kafka host)
```

From Jenkins pod:
```bash
kcat -L -b 192.168.1.77:9091     # Dev
kcat -L -b 192.168.1.77:9094     # Prod
```

**Note**: Cannot connect to `192.168.1.77` from the Kafka host itself (hairpin NAT). Use `127.0.0.1` for local testing.

## 🚀 Jenkins Pipeline Example

```groovy
pipeline {
    environment {
        KAFKA_DEV = '192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093'
        KAFKA_PROD = '192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096'
    }
    
    stages {
        stage('Deploy to Dev') {
            steps {
                sh "kafka-topics.sh --bootstrap-server ${KAFKA_DEV} --list"
            }
        }
        
        stage('Deploy to Prod') {
            when { branch 'main' }
            steps {
                sh "kafka-topics.sh --bootstrap-server ${KAFKA_PROD} --list"
            }
        }
    }
}
```

## 🔍 Troubleshooting

### "Connection refused" from Jenkins
1. Run `./configure-firewall.sh` on Kafka host
2. Check VMs: `vagrant status`
3. Check Kafka: `vagrant ssh kafka-dev-1 -c 'sudo rc-service kafka status'`

### Works on host, fails from Jenkins
- Firewall issue. Ensure ports 9091-9096 are open to your network

### Wrong broker IPs in metadata
```bash
# Should show 192.168.1.77:909x
kcat -L -b 127.0.0.1:9091
```

## 📁 Full Documentation

See `JENKINS-CONNECTIVITY.md` for complete details including:
- Security configuration
- Performance tuning
- Monitoring
- Advanced troubleshooting
