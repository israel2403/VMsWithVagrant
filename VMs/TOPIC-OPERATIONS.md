# Kafka Topic Operations Guide

Complete guide for creating, listing, and deleting topics with replication.

## Bootstrap Servers

```bash
# Dev: 192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092
# Prod: 192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092
```

## Development Cluster

### Create Topic
```bash
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --create --topic my-dev-topic --bootstrap-server 192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092 --partitions 3 --replication-factor 3"
```

### List Topics
```bash
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server 192.168.50.11:9092"
```

### Describe Topic
```bash
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --describe --topic my-dev-topic --bootstrap-server 192.168.50.11:9092"
```

### Delete Topic
```bash
vagrant ssh kafka-dev-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --delete --topic my-dev-topic --bootstrap-server 192.168.50.11:9092"
```

## Production Cluster

### Create Topic
```bash
vagrant ssh kafka-prod-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --create --topic my-prod-topic --bootstrap-server 192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092 --partitions 3 --replication-factor 3"
```

### List Topics
```bash
vagrant ssh kafka-prod-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server 192.168.50.21:9092"
```

### Describe Topic
```bash
vagrant ssh kafka-prod-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --describe --topic my-prod-topic --bootstrap-server 192.168.50.21:9092"
```

### Delete Topic
```bash
vagrant ssh kafka-prod-1 -c "/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --delete --topic my-prod-topic --bootstrap-server 192.168.50.21:9092"
```

## Complete Test Scripts

### Test Dev Cluster
```bash
vagrant ssh kafka-dev-1 -c "
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --create --topic test --bootstrap-server 192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092 --partitions 3 --replication-factor 3 && \
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server 192.168.50.11:9092 && \
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --describe --topic test --bootstrap-server 192.168.50.11:9092 && \
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --delete --topic test --bootstrap-server 192.168.50.11:9092
"
```

### Test Prod Cluster
```bash
vagrant ssh kafka-prod-1 -c "
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --create --topic test --bootstrap-server 192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092 --partitions 3 --replication-factor 3 && \
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --list --bootstrap-server 192.168.50.21:9092 && \
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --describe --topic test --bootstrap-server 192.168.50.21:9092 && \
/opt/kafka/kafka_2.13-3.6.1/bin/kafka-topics.sh --delete --topic test --bootstrap-server 192.168.50.21:9092
"
```
