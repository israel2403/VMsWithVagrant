# Kafka Multi-Broker Architecture

## Overview

This setup creates **two independent 3-broker Kafka clusters** running in KRaft mode (no Zookeeper):
- **Development Cluster**: 3 brokers for testing and development
- **Production Cluster**: 3 brokers for production workloads

## Cluster Topology

### Development Cluster
```
┌─────────────────────────────────────────────────┐
│         Development Kafka Cluster               │
├─────────────────────────────────────────────────┤
│                                                 │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐
│  │ kafka-dev-1  │  │ kafka-dev-2  │  │ kafka-dev-3  │
│  │ .50.11:9092  │  │ .50.12:9092  │  │ .50.13:9092  │
│  │ Node ID: 1   │  │ Node ID: 2   │  │ Node ID: 3   │
│  │ 2GB RAM      │  │ 2GB RAM      │  │ 2GB RAM      │
│  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘
│         │                 │                 │
│         └─────────────────┴─────────────────┘
│              KRaft Controller Quorum
│              (Port 9093 - Internal)
└─────────────────────────────────────────────────┘
```

### Production Cluster
```
┌─────────────────────────────────────────────────┐
│        Production Kafka Cluster                 │
├─────────────────────────────────────────────────┤
│                                                 │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐
│  │ kafka-prod-1 │  │ kafka-prod-2 │  │ kafka-prod-3 │
│  │ .50.21:9092  │  │ .50.22:9092  │  │ .50.23:9092  │
│  │ Node ID: 1   │  │ Node ID: 2   │  │ Node ID: 3   │
│  │ 2GB RAM      │  │ 2GB RAM      │  │ 2GB RAM      │
│  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘
│         │                 │                 │
│         └─────────────────┴─────────────────┘
│              KRaft Controller Quorum
│              (Port 9093 - Internal)
└─────────────────────────────────────────────────┘
```

## IP Address Allocation

### Development Cluster
| Broker | IP Address | Client Port | Controller Port | Hostname |
|--------|------------|-------------|-----------------|----------|
| Broker 1 | 192.168.50.11 | 9092 | 9093 | kafka-dev-1 |
| Broker 2 | 192.168.50.12 | 9092 | 9093 | kafka-dev-2 |
| Broker 3 | 192.168.50.13 | 9092 | 9093 | kafka-dev-3 |

**Bootstrap Servers:** `192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092`
**Cluster ID:** `Nv1oNOfsSziPm5aDjpRTxg`

### Production Cluster
| Broker | IP Address | Client Port | Controller Port | Hostname |
|--------|------------|-------------|-----------------|----------|
| Broker 1 | 192.168.50.21 | 9092 | 9093 | kafka-prod-1 |
| Broker 2 | 192.168.50.22 | 9092 | 9093 | kafka-prod-2 |
| Broker 3 | 192.168.50.23 | 9092 | 9093 | kafka-prod-3 |

**Bootstrap Servers:** `192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092`
**Cluster ID:** `9ZiwT0fbRfyUUidryAyUZg`

## KRaft Mode Configuration

### What is KRaft?
KRaft (Kafka Raft) is Kafka's built-in consensus protocol that **eliminates the need for Zookeeper**. Each broker acts as both:
1. **Broker**: Handles client requests (produce/consume)
2. **Controller**: Participates in cluster metadata management

### Controller Quorum
- All 3 brokers participate in the controller quorum
- Quorum requires majority (2 out of 3) for consensus
- Controller leader is elected automatically
- Metadata is replicated across all controllers

### Controller Quorum Configuration
**Dev Cluster:**
```
controller.quorum.voters=1@192.168.50.11:9093,2@192.168.50.12:9093,3@192.168.50.13:9093
```

**Prod Cluster:**
```
controller.quorum.voters=1@192.168.50.21:9093,2@192.168.50.22:9093,3@192.168.50.23:9093
```

## Replication & Fault Tolerance

### Data Replication
- **Default Replication Factor**: 3
- **Min In-Sync Replicas**: 2
- Each partition has 3 replicas across the 3 brokers
- Data is automatically distributed and balanced

### Example Topic with 3 Partitions
```
Topic: my-topic
Partitions: 3
Replication Factor: 3

Partition 0: Leader=1, Replicas=[1,2,3], ISR=[1,2,3]
Partition 1: Leader=2, Replicas=[2,3,1], ISR=[2,3,1]
Partition 2: Leader=3, Replicas=[3,1,2], ISR=[3,1,2]
```

### Fault Tolerance
| Scenario | Result |
|----------|--------|
| 1 broker down | ✅ Cluster operational (quorum: 2/3) |
| 2 brokers down | ❌ Cluster unavailable (quorum lost) |
| Network partition | Leader election in majority partition |

### Guarantees
- **Durability**: With RF=3 and min.insync.replicas=2, data is safe on at least 2 brokers
- **Availability**: Cluster survives 1 broker failure
- **Consistency**: KRaft ensures consistent metadata across all brokers

## Resource Allocation

### Per Broker
- **RAM**: 2GB
- **CPU**: 2 cores
- **Disk**: Allocated by Libvirt (dynamic, 128GB max)
- **OS**: Alpine Linux 3.18 (minimal footprint ~150MB)

### Total Resources
- **Dev Cluster**: 6GB RAM, 6 CPUs (across 3 VMs)
- **Prod Cluster**: 6GB RAM, 6 CPUs (across 3 VMs)
- **Total**: 12GB RAM, 12 CPUs (6 VMs)

### Kafka Memory Usage
- JVM Heap: Default ~1GB per broker
- Page cache: Uses remaining RAM for disk caching
- Total per broker: ~1.5-1.8GB under load

## Network Architecture

### Port Usage
| Port | Protocol | Purpose |
|------|----------|---------|
| 9092 | PLAINTEXT | Client connections (produce/consume) |
| 9093 | PLAINTEXT | Controller communication (internal) |

### Client Connections

#### Internal Access (within VMs)
Clients on the same libvirt network (192.168.50.x) connect directly:
```properties
# Development
bootstrap.servers=192.168.50.11:9092,192.168.50.12:9092,192.168.50.13:9092

# Production
bootstrap.servers=192.168.50.21:9092,192.168.50.22:9092,192.168.50.23:9092
```

#### External Access (from Jenkins K8s or other servers)
External clients (including Jenkins) connect via host port forwarding:
```properties
# Development
bootstrap.servers=192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093

# Production
bootstrap.servers=192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096
```

**Port Forwarding Mapping**:
- Dev: Host ports 9091-9093 → VM ports 9092 (on .11, .12, .13)
- Prod: Host ports 9094-9096 → VM ports 9092 (on .21, .22, .23)
- Host IP: `192.168.1.77` (accessible from LAN)
- Brokers advertise host IP for external client metadata

**Testing Note**: From the Kafka host itself, use `127.0.0.1:909x` instead of `192.168.1.77:909x` due to hairpin NAT limitations.

### Network Topology
```
Jenkins/External Clients (192.168.1.x or other networks)
        ↓
    Host:9091-9096 (192.168.1.77)
        ↓ Port Forward (SSH tunnels by libvirt)
    Libvirt Network (192.168.50.0/24)
        ↓
    Kafka VMs (.11-.13 dev, .21-.23 prod)
```

### Inter-Broker Communication
- Brokers communicate on port 9092 for replication
- Controllers communicate on port 9093 for metadata
- All internal traffic on libvirt private network (192.168.50.0/24)
- External access via host port forwarding (managed by Vagrant/libvirt)

## High Availability Features

### Automatic Failover
1. **Broker Failure**: Partitions automatically re-elect leaders from ISR
2. **Controller Failure**: New controller elected via KRaft consensus
3. **Network Partition**: Majority partition continues operating

### Split-Brain Prevention
- KRaft quorum requires majority (2/3)
- Only one controller leader at a time
- Fencing mechanism prevents dual leadership

### Data Recovery
- Replica lag monitoring
- Automatic replica catch-up when broker rejoins
- Configurable retention policies

## Scalability Considerations

### Current Setup
- 3 brokers per cluster
- Max replication factor: 3
- Suitable for: Development, testing, small production workloads

### Scaling Options
1. **Vertical Scaling**: Increase RAM/CPU per broker (edit Vagrantfile)
2. **Horizontal Scaling**: Add more brokers (requires Vagrantfile modification)
3. **Storage Scaling**: Attach additional disks to VMs

### Adding More Brokers
To add a 4th broker to dev cluster:
1. Assign new IP (e.g., 192.168.50.14)
2. Set `KAFKA_NODE_ID=4`
3. Update `controller.quorum.voters` on all brokers
4. Rolling restart existing brokers
5. Topics will automatically rebalance

## Performance Characteristics

### Throughput
- **Per Broker**: ~50-100MB/s (limited by VM I/O)
- **Cluster**: Scales linearly with partitions
- **Bottleneck**: Typically network or disk I/O

### Latency
- **LAN latency**: ~1-2ms between brokers
- **Replication latency**: ~5-10ms for min.insync.replicas=2
- **End-to-end**: Depends on producer acks setting

### Recommended Producer Settings
```properties
acks=all                    # Wait for all replicas
retries=3                   # Retry on failure
compression.type=lz4        # Compress for network efficiency
batch.size=16384            # Batch messages for throughput
linger.ms=10                # Small delay for batching
```

### Recommended Consumer Settings
```properties
enable.auto.commit=false    # Manual commit for at-least-once
max.poll.records=500        # Moderate batch size
session.timeout.ms=30000    # Allow time for processing
```

## Monitoring & Observability

### Key Metrics to Monitor
1. **Broker Health**: CPU, memory, disk usage
2. **Partition Metrics**: Under-replicated partitions
3. **Replication Lag**: ISR shrink/expand events
4. **Request Latency**: Produce/fetch latency
5. **Network**: Bytes in/out per broker

### Monitoring Tools
- **JMX Metrics**: Exposed on each broker
- **Kafka Manager**: Web UI for cluster management
- **Prometheus + Grafana**: For time-series monitoring
- **Kafka CLI**: Built-in monitoring tools

### Health Check Commands
```bash
# Check cluster status
kafka-metadata --bootstrap-server $BROKERS --describe --brokers

# Under-replicated partitions
kafka-topics --bootstrap-server $BROKERS --describe --under-replicated-partitions

# Consumer lag
kafka-consumer-groups --bootstrap-server $BROKERS --describe --group my-group
```

## Security Considerations

### Current Setup (Development)
⚠️ **No authentication or encryption enabled**
- Suitable for: Development, isolated test environments
- Not suitable for: Production, internet-facing deployments

### Production Hardening (TODO)
1. **Authentication**: SASL/SCRAM or mTLS
2. **Encryption**: TLS for client and inter-broker
3. **Authorization**: Kafka ACLs for topic access
4. **Network**: Firewall rules, VPN access
5. **Secrets**: Secure credential management

## Backup & Recovery

### Data Persistence
- Data stored in `/opt/kafka/kafka_*/data/kraft-combined-logs`
- Retention policy: 7 days (configurable)
- Compaction: Not enabled by default

### Backup Strategy
1. **VM Snapshots**: Use VirtualBox snapshots for full state
2. **Data Replication**: RF=3 provides redundancy
3. **Topic Mirroring**: Use MirrorMaker for off-site backup
4. **Configuration Backup**: Version control for configs

### Disaster Recovery
1. **Single Broker Loss**: Automatic recovery from replicas
2. **Multiple Brokers**: Restore from snapshots
3. **Full Cluster Loss**: Restore from off-site backups

## Integration with Jenkins

### Jenkins Connectivity

**Option 1: Via Host Port Forwarding (Recommended)**
```
Jenkins K8s Pod → Host IP:9091 → kafka-dev-1 (192.168.50.11:9092)
                → Host IP:9092 → kafka-dev-2 (192.168.50.12:9092)
                → Host IP:9093 → kafka-dev-3 (192.168.50.13:9092)
```

**Option 2: Direct Private Network Access**
```
Jenkins K8s Pod → 192.168.50.11:9092 (kafka-dev-1)
                → 192.168.50.12:9092 (kafka-dev-2)
                → 192.168.50.13:9092 (kafka-dev-3)
```
(Requires network routing configuration)

### Environment Segregation
- **Dev Jenkins Jobs**: Use `KAFKA_DEV_BROKERS`
- **Prod Jenkins Jobs**: Use `KAFKA_PROD_BROKERS`
- Separate pipelines prevent cross-environment accidents

### Deployment Patterns
1. **Topic Management**: Create/update topics via pipeline
2. **Configuration**: Deploy app configs as Kafka messages
3. **Schema Management**: Deploy Avro/Protobuf schemas
4. **Monitoring**: Verify deployments succeed

## Network Architecture

**Network Type:** Libvirt private network  
**Network Name:** kafka-dev-network (shared by all 6 VMs)  
**Subnet:** 192.168.50.0/24  
**Provider:** KVM/Libvirt (not VirtualBox)

### Access Methods

1. **From Host via Port Forwarding:**
   - kafka-dev-1: localhost:9091
   - kafka-dev-2: localhost:9092
   - kafka-dev-3: localhost:9093
   - kafka-prod-1: localhost:9094
   - kafka-prod-2: localhost:9095
   - kafka-prod-3: localhost:9096

2. **Direct Access (from VMs or host):**
   - Use private IPs: 192.168.50.11-13 (dev), 192.168.50.21-23 (prod)

3. **From Jenkins K8s:**
   - Use host IP with port forwarding: `HOST_IP:9091,HOST_IP:9092,HOST_IP:9093`

## Comparison: Single vs Multi-Broker

| Feature | Single Broker | 3-Broker Cluster (Current Setup) |
|---------|---------------|----------------------------------|
| High Availability | ❌ No | ✅ Yes (1 failure tolerance) |
| Data Replication | ❌ No | ✅ Yes (RF=3) |
| Fault Tolerance | ❌ None | ✅ Survives 1 broker down |
| Performance | Lower | Higher (parallel processing) |
| Complexity | Simple | Moderate |
| Resources | 2GB RAM | 6GB RAM per cluster (12GB total) |
| Production Ready | ❌ No | ✅ Yes (with security hardening) |
| Virtualization | N/A | Libvirt/KVM |

## Conclusion

This multi-broker setup provides:
- ✅ **High availability** with automatic failover
- ✅ **Data durability** with 3x replication
- ✅ **Fault tolerance** for 1 broker failure
- ✅ **Production-like architecture** for realistic testing
- ✅ **Separate environments** (dev/prod isolation)
- ✅ **KRaft mode** (no Zookeeper complexity)

Perfect for development, testing, and small production workloads!
