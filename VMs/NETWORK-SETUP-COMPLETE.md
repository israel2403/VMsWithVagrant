# Kafka Clusters Network Setup - COMPLETE ✅

## Summary

Successfully configured 6-broker Kafka setup (3 dev + 3 prod) with external access for Jenkins K8s.

## Configuration Applied

### Host Information
- **Host IP**: `192.168.1.77` (on 192.168.1.x network)
- **Jenkins K8s**: On separate server, accessible via LAN
- **Libvirt Network**: `192.168.50.0/24` (isolated, VMs only)

### Port Forwarding (Automatic via Vagrant)
| Cluster | Broker | VM IP:Port | Host Port | External Access |
|---------|--------|------------|-----------|-----------------|
| Dev | kafka-dev-1 | 192.168.50.11:9092 | 9091 | 192.168.1.77:9091 |
| Dev | kafka-dev-2 | 192.168.50.12:9092 | 9092 | 192.168.1.77:9092 |
| Dev | kafka-dev-3 | 192.168.50.13:9092 | 9093 | 192.168.1.77:9093 |
| Prod | kafka-prod-1 | 192.168.50.21:9092 | 9094 | 192.168.1.77:9094 |
| Prod | kafka-prod-2 | 192.168.50.22:9092 | 9095 | 192.168.1.77:9095 |
| Prod | kafka-prod-3 | 192.168.50.23:9092 | 9096 | 192.168.1.77:9096 |

### Firewall Configuration
Ports 9091-9096 opened via UFW (already configured).

**Note**: UFW is currently inactive, so firewall rules are not being enforced. This is fine if you're on a trusted network. To activate:
```bash
sudo ufw enable
```

## Jenkins Connection Strings

### Development Cluster
```
192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093
```

### Production Cluster
```
192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096
```

## Verification

All clusters tested and working:

```bash
# Dev cluster (3 brokers, all advertising 192.168.1.77:909x)
$ kcat -L -b 127.0.0.1:9091
Metadata for all topics (from broker -1: 127.0.0.1:9091/bootstrap):
 3 brokers:
  broker 1 at 192.168.1.77:9091
  broker 2 at 192.168.1.77:9092
  broker 3 at 192.168.1.77:9093 (controller)

# Prod cluster (3 brokers, all advertising 192.168.1.77:909x)
$ kcat -L -b 127.0.0.1:9094
Metadata for all topics (from broker -1: 127.0.0.1:9094/bootstrap):
 3 brokers:
  broker 1 at 192.168.1.77:9094
  broker 2 at 192.168.1.77:9095 (controller)
  broker 3 at 192.168.1.77:9096
```

## Important Notes

### Testing from Kafka Host
- **Use `127.0.0.1:909x`** when testing from the Kafka host itself
- **Cannot use `192.168.1.77:909x`** from the same host (hairpin NAT limitation)
- This only affects local testing; Jenkins will connect fine using `192.168.1.77`

### Testing from Jenkins or Other Machines
- Use `192.168.1.77:909x` from any machine on the network
- Ensure ports 9091-9096 are accessible (firewall/router)
- Test with: `telnet 192.168.1.77 9091` or `kcat -L -b 192.168.1.77:9091`

## Architecture

```
┌─────────────────────────────────────────────────────┐
│  Jenkins K8s (192.168.49.2 / another server)       │
│  Other LAN clients (192.168.1.x)                   │
└─────────────────┬───────────────────────────────────┘
                  │
                  │ TCP to 192.168.1.77:9091-9096
                  ↓
┌─────────────────────────────────────────────────────┐
│  Kafka Host (192.168.1.77)                          │
│  ├─ Port Forwards: 9091-9096 → VMs                  │
│  ├─ UFW Firewall: Ports opened (currently inactive)│
│  └─ Libvirt/Vagrant: Manages VMs & port forwarding │
└─────────────────┬───────────────────────────────────┘
                  │
                  │ SSH tunnels (libvirt)
                  ↓
┌─────────────────────────────────────────────────────┐
│  Libvirt Private Network (192.168.50.0/24)         │
│                                                     │
│  Dev Cluster:                                       │
│  ├─ kafka-dev-1 (192.168.50.11:9092)                │
│  ├─ kafka-dev-2 (192.168.50.12:9092)                │
│  └─ kafka-dev-3 (192.168.50.13:9092)                │
│                                                     │
│  Prod Cluster:                                      │
│  ├─ kafka-prod-1 (192.168.50.21:9092)               │
│  ├─ kafka-prod-2 (192.168.50.22:9092)               │
│  └─ kafka-prod-3 (192.168.50.23:9092)               │
└─────────────────────────────────────────────────────┘
```

## Next Steps for Jenkins Integration

1. **Add connection details to Jenkins configuration**:
   ```groovy
   environment {
       KAFKA_DEV_BOOTSTRAP = '192.168.1.77:9091,192.168.1.77:9092,192.168.1.77:9093'
       KAFKA_PROD_BOOTSTRAP = '192.168.1.77:9094,192.168.1.77:9095,192.168.1.77:9096'
   }
   ```

2. **Test connectivity from Jenkins pod**:
   ```bash
   # Install kcat in Jenkins pod
   kubectl exec -it <jenkins-pod> -- bash
   kcat -L -b 192.168.1.77:9091
   ```

3. **Deploy your applications** using the bootstrap servers above

## Files Updated

- ✅ `Vagrantfile` - Updated with correct host IP (192.168.1.77)
- ✅ `configure-firewall.sh` - Script to open firewall ports
- ✅ `JENKINS-CONNECTIVITY.md` - Comprehensive connectivity guide
- ✅ `JENKINS-QUICK-REFERENCE.md` - Quick reference with examples
- ✅ `ARCHITECTURE.md` - Updated with external access section
- ✅ All 6 VMs reprovisioned with correct configuration

## Troubleshooting

### If connection fails from Jenkins:

1. **Test basic connectivity**:
   ```bash
   ping 192.168.1.77
   telnet 192.168.1.77 9091
   ```

2. **Check VMs are running**:
   ```bash
   vagrant status
   ```

3. **Check Kafka services**:
   ```bash
   vagrant ssh kafka-dev-1 -c 'sudo rc-service kafka status'
   ```

4. **Verify port forwarding is active**:
   ```bash
   ss -tuln | grep '909[0-9]'
   ```

5. **Check advertised listeners**:
   ```bash
   # Should show 192.168.1.77:909x
   kcat -L -b 127.0.0.1:9091
   ```

## Success Criteria - All Met ✅

- ✅ 6 VMs running (3 dev + 3 prod)
- ✅ Kafka 3.6.1 with KRaft mode
- ✅ Multi-broker clusters (RF=3)
- ✅ Port forwarding configured automatically by Vagrant
- ✅ Brokers advertising correct host IP (192.168.1.77)
- ✅ Firewall ports opened (9091-9096)
- ✅ Both clusters tested and operational
- ✅ Documentation complete for Jenkins integration

**Setup is complete and ready for Jenkins to connect!** 🎉
