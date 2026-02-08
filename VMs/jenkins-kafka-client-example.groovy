// Jenkins Shared Pipeline for Kafka Deployments
// This pipeline demonstrates how to interact with your Kafka VMs from Jenkins

pipeline {
    agent any
    
    parameters {
        choice(
            name: 'ENVIRONMENT',
            choices: ['dev', 'prod'],
            description: 'Select target Kafka environment'
        )
        string(
            name: 'TOPIC_NAME',
            defaultValue: 'my-app-topic',
            description: 'Kafka topic name'
        )
        string(
            name: 'PARTITIONS',
            defaultValue: '3',
            description: 'Number of partitions'
        )
    }
    
    environment {
        // Define Kafka broker clusters (comma-separated bootstrap servers)
        KAFKA_DEV_BROKERS = 'kafka-dev-1.local:9092,kafka-dev-2.local:9092,kafka-dev-3.local:9092'
        KAFKA_PROD_BROKERS = 'kafka-prod-1.local:9092,kafka-prod-2.local:9092,kafka-prod-3.local:9092'
        
        // Select brokers based on environment
        KAFKA_BROKERS = "${params.ENVIRONMENT == 'dev' ? env.KAFKA_DEV_BROKERS : env.KAFKA_PROD_BROKERS}"
    }
    
    stages {
        stage('Validate Environment') {
            steps {
                script {
                    echo "Deploying to ${params.ENVIRONMENT} environment"
                    echo "Kafka Brokers: ${env.KAFKA_BROKERS}"
                }
            }
        }
        
        stage('Test Connectivity') {
            steps {
                script {
                    def brokerHosts = params.ENVIRONMENT == 'dev' ? 
                        ['kafka-dev-1.local', 'kafka-dev-2.local', 'kafka-dev-3.local'] : 
                        ['kafka-prod-1.local', 'kafka-prod-2.local', 'kafka-prod-3.local']
                    
                    sh """
                        echo "Testing connectivity to ${params.ENVIRONMENT} Kafka cluster..."
                        
                        # Test first broker
                        echo "Testing ${brokerHosts[0]}..."
                        nslookup ${brokerHosts[0]} || echo "Warning: DNS resolution failed"
                        
                        timeout 5 bash -c "cat < /dev/null > /dev/tcp/${brokerHosts[0]}/9092" && \
                            echo "✓ ${brokerHosts[0]} is reachable" || {
                            echo "✗ Cannot connect to Kafka at ${brokerHosts[0]}:9092"
                            exit 1
                        }
                        
                        echo "✓ Kafka cluster is accessible"
                    """
                }
            }
        }
        
        stage('Check Kafka Cluster') {
            steps {
                container('kafka-tools') { // Assumes you have a kafka-tools container in your pod template
                    sh """
                        echo "Checking Kafka cluster metadata..."
                        kafka-broker-api-versions --bootstrap-server ${env.KAFKA_BROKERS} || {
                            echo "Failed to connect to Kafka brokers"
                            exit 1
                        }
                        
                        echo "Listing cluster brokers..."
                        kafka-metadata --bootstrap-server ${env.KAFKA_BROKERS} --describe --brokers || true
                    """
                }
            }
        }
        
        stage('Create/Update Topic') {
            steps {
                container('kafka-tools') {
                    sh """
                        # Check if topic exists
                        if kafka-topics --bootstrap-server ${env.KAFKA_BROKERS} --list | grep -q "^${params.TOPIC_NAME}\$"; then
                            echo "Topic ${params.TOPIC_NAME} already exists"
                            kafka-topics --bootstrap-server ${env.KAFKA_BROKERS} --describe --topic ${params.TOPIC_NAME}
                        else
                            echo "Creating topic ${params.TOPIC_NAME} with replication factor 3..."
                            kafka-topics --bootstrap-server ${env.KAFKA_BROKERS} \
                                --create \
                                --topic ${params.TOPIC_NAME} \
                                --partitions ${params.PARTITIONS} \
                                --replication-factor 3 \
                                --config min.insync.replicas=2 \
                                --config retention.ms=604800000
                            
                            echo "✓ Topic created successfully with 3 replicas"
                            
                            # Show replica distribution
                            kafka-topics --bootstrap-server ${env.KAFKA_BROKERS} --describe --topic ${params.TOPIC_NAME}
                        fi
                    """
                }
            }
        }
        
        stage('Deploy Application Config') {
            steps {
                script {
                    // Example: Deploy application configuration to Kafka as messages
                    container('kafka-tools') {
                        sh """
                            echo "Deploying configuration to Kafka cluster..."
                            
                            # Example: Send configuration message
                            echo '{"app":"myapp","version":"1.0.0","environment":"${params.ENVIRONMENT}"}' | \
                                kafka-console-producer --bootstrap-server ${env.KAFKA_BROKERS} \
                                --topic ${params.TOPIC_NAME} \
                                --property "parse.key=true" \
                                --property "key.separator=:" \
                                --request-required-acks all
                            
                            echo "✓ Configuration deployed to all replicas"
                        """
                    }
                }
            }
        }
        
        stage('Verify Deployment') {
            steps {
                container('kafka-tools') {
                    sh """
                        echo "Verifying topic configuration..."
                        kafka-topics --bootstrap-server ${env.KAFKA_BROKERS} --describe --topic ${params.TOPIC_NAME}
                        
                        echo "Checking consumer groups..."
                        kafka-consumer-groups --bootstrap-server ${env.KAFKA_BROKERS} --list || true
                        
                        echo "Verifying cluster health..."
                        kafka-broker-api-versions --bootstrap-server ${env.KAFKA_BROKERS} | grep -c "id:" || true
                    """
                }
            }
        }
    }
    
    post {
        success {
            echo "✓ Deployment to ${params.ENVIRONMENT} completed successfully"
        }
        failure {
            echo "✗ Deployment to ${params.ENVIRONMENT} failed"
        }
        always {
            cleanWs()
        }
    }
}

// Pod template example for Jenkins Kubernetes plugin
// Add this to your Jenkins configuration or as a separate podTemplate

/*
podTemplate(
    label: 'kafka-deployment',
    containers: [
        containerTemplate(
            name: 'kafka-tools',
            image: 'confluentinc/cp-kafka:7.5.3',
            command: 'cat',
            ttyEnabled: true
        )
    ]
) {
    node('kafka-deployment') {
        // Your pipeline code here
    }
}
*/
