#!/bin/sh
set -e

echo "=== Starting Kafka KRaft provisioning for ${KAFKA_ENV} environment ==="

# Update system and install dependencies
echo "Installing dependencies..."
apk update
apk add --no-cache openjdk17-jre bash curl wget tar

# Create kafka user
echo "Creating kafka user..."
addgroup -S kafka 2>/dev/null || true
adduser -S -G kafka -h /opt/kafka -s /bin/bash kafka 2>/dev/null || true

# Download and install Kafka (latest stable version 3.6.1)
KAFKA_VERSION="3.6.1"
SCALA_VERSION="2.13"
KAFKA_DIR="/opt/kafka"

if [ ! -d "$KAFKA_DIR/kafka_${SCALA_VERSION}-${KAFKA_VERSION}" ]; then
    echo "Downloading Kafka ${KAFKA_VERSION}..."
    cd /tmp
    wget -q https://archive.apache.org/dist/kafka/${KAFKA_VERSION}/kafka_${SCALA_VERSION}-${KAFKA_VERSION}.tgz
    
    echo "Extracting Kafka..."
    tar -xzf kafka_${SCALA_VERSION}-${KAFKA_VERSION}.tgz
    mv kafka_${SCALA_VERSION}-${KAFKA_VERSION} ${KAFKA_DIR}/
    rm kafka_${SCALA_VERSION}-${KAFKA_VERSION}.tgz
fi

KAFKA_HOME="${KAFKA_DIR}/kafka_${SCALA_VERSION}-${KAFKA_VERSION}"

# Create necessary directories
echo "Creating Kafka directories..."
mkdir -p ${KAFKA_HOME}/data/kraft-combined-logs
mkdir -p /var/log/kafka
chown -R kafka:kafka ${KAFKA_DIR}
chown -R kafka:kafka /var/log/kafka

# Use provided cluster UUID for KRaft or generate one
if [ -z "${KAFKA_CLUSTER_ID}" ]; then
    CLUSTER_ID=$(${KAFKA_HOME}/bin/kafka-storage.sh random-uuid)
    echo "Generated Cluster ID: ${CLUSTER_ID}"
else
    CLUSTER_ID="${KAFKA_CLUSTER_ID}"
    echo "Using Cluster ID: ${CLUSTER_ID}"
fi

# Create KRaft configuration
echo "Creating KRaft configuration..."
cat > ${KAFKA_HOME}/config/kraft/server-${KAFKA_ENV}.properties <<EOF
# Server Basics
process.roles=broker,controller
node.id=${KAFKA_NODE_ID}
controller.quorum.voters=${KAFKA_CONTROLLER_QUORUM_VOTERS}

# Socket Server Settings
listeners=PLAINTEXT://:9092,CONTROLLER://:9093
advertised.listeners=${KAFKA_ADVERTISED_LISTENERS}
controller.listener.names=CONTROLLER
listener.security.protocol.map=CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT
inter.broker.listener.name=PLAINTEXT

# Log Basics
log.dirs=${KAFKA_HOME}/data/kraft-combined-logs
num.partitions=3
default.replication.factor=3
offsets.topic.replication.factor=3
transaction.state.log.replication.factor=3
transaction.state.log.min.isr=2
min.insync.replicas=2

# Log Retention
log.retention.hours=168
log.segment.bytes=1073741824
log.retention.check.interval.ms=300000

# Environment specific settings
broker.rack=${KAFKA_ENV}
EOF

# Format storage directory with cluster ID
echo "Formatting Kafka storage with KRaft..."
su kafka -c "${KAFKA_HOME}/bin/kafka-storage.sh format -t ${CLUSTER_ID} -c ${KAFKA_HOME}/config/kraft/server-${KAFKA_ENV}.properties"

# Create systemd service
echo "Creating systemd service..."
cat > /etc/init.d/kafka <<'INITEOF'
#!/sbin/openrc-run

name="kafka"
description="Apache Kafka KRaft Mode"

KAFKA_HOME="/opt/kafka/kafka_2.13-3.6.1"
KAFKA_USER="kafka"
KAFKA_CONFIG="${KAFKA_HOME}/config/kraft/server-${KAFKA_ENV}.properties"
KAFKA_LOG="/var/log/kafka/kafka.log"

command="${KAFKA_HOME}/bin/kafka-server-start.sh"
command_args="${KAFKA_CONFIG}"
command_user="${KAFKA_USER}"
command_background="yes"
pidfile="/run/${RC_SVCNAME}.pid"
output_log="${KAFKA_LOG}"
error_log="${KAFKA_LOG}"

depend() {
    need net
    after firewall
}
INITEOF

chmod +x /etc/init.d/kafka

# Set environment variable in the init script
sed -i "s/\${KAFKA_ENV}/${KAFKA_ENV}/g" /etc/init.d/kafka

# Enable and start Kafka service
echo "Enabling Kafka service..."
rc-update add kafka default
rc-service kafka start

# Wait for Kafka process to start
echo "Waiting for Kafka process to start..."
sleep 8

# Check if Kafka process is running
if pgrep -f "kafka.Kafka" > /dev/null; then
    echo "✓ Kafka process is running!"
else
    echo "⚠ Kafka process not detected yet, checking logs..."
    tail -20 /var/log/kafka/kafka.log || true
fi

echo ""
echo "=== Kafka Node ${KAFKA_NODE_ID} Provisioning Complete ==="
echo "Environment: ${KAFKA_ENV}"
echo "Node ID: ${KAFKA_NODE_ID}"
echo "Advertised Listeners: ${KAFKA_ADVERTISED_LISTENERS}"
echo "Cluster ID: ${CLUSTER_ID}"
echo ""
echo "Note: Kafka uses KRaft mode and requires 2/3 brokers for quorum."
echo "The cluster will become operational once at least 2 brokers are running."
echo ""
echo "Check Kafka logs: vagrant ssh kafka-${KAFKA_ENV}-${KAFKA_NODE_ID} -c 'sudo tail -f /var/log/kafka/kafka.log'"
echo "Check Kafka status: vagrant ssh kafka-${KAFKA_ENV}-${KAFKA_NODE_ID} -c 'sudo rc-service kafka status'"
echo ""
echo "✓ Provisioning completed successfully!"
