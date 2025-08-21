# GPT-Core.cloud – Distributed Cluster Architecture & Roadmap

## Table of Contents
1. [Introduction](#introduction)
2. [Work Done Till Now](#work-done-till-now)
3. [Planned Architecture](#planned-architecture)
4. [Cluster Management](#cluster-management)
5. [Key Principles](#key-principles)
6. [Next Steps](#next-steps)
7. [Architecture Diagrams](#architecture-diagrams)
8. [Helper Scripts & Configuration](#helper-scripts--configuration)

---

## Introduction

GPT-Core.cloud is a distributed cluster infrastructure platform designed to democratize access to GPU compute resources for AI inference workloads. The platform enables individuals and organizations to contribute their GPU resources to a federated network while providing users with seamless access to distributed compute power through a unified API.

**Core Value Proposition:**
- **For Resource Providers:** Monetize idle GPU capacity with minimal setup
- **For Users:** Access distributed GPU compute at competitive rates with OpenRouter-style simplicity
- **For the Network:** Build a resilient, globally distributed AI inference infrastructure

The platform addresses the growing demand for GPU compute while creating a sustainable economic model that benefits both resource providers and consumers.

---

## Work Done Till Now

### Proof of Concept (PoC) Implementation

Our current PoC demonstrates the fundamental viability of the GPT-Core.cloud architecture:

#### Infrastructure Components
- **GCP Head Node:** Primary cluster controller managing job distribution and node coordination
- **GCP Worker VM:** Cloud-based compute node for baseline capacity
- **Mac Mini Integration:** Successfully onboarded personal hardware via Tailscale VPN
- **Network Layer:** Secure mesh networking enabling hybrid cloud-edge deployments

#### Technical Achievements
- **Distributed Inference:** Successfully executed AI inference jobs across heterogeneous hardware
- **Heartbeat System:** Implemented and tuned node health monitoring with optimal performance
- **Secure Connectivity:** Established encrypted communication channels between all node types
- **Resource Discovery:** Automated detection and registration of new compute nodes

#### Validation Results
- ✅ Cross-platform compatibility (Linux VMs + macOS hardware)
- ✅ Network reliability over VPN connections
- ✅ Job scheduling and execution across distributed nodes
- ✅ Real-time monitoring and health checking
- ✅ Graceful handling of node failures and recovery

This PoC validates our core architectural assumptions and provides a solid foundation for scaling to production.

---

## Planned Architecture

### Multi-Cluster Federation System

The production GPT-Core.cloud architecture will consist of multiple autonomous clusters federated through a global control plane:

#### System Overview
```
Users → Global Load Balancer → Regional Cluster Heads → Local Worker Nodes
                ↓
        Billing & Usage Tracking → Payment Processing
```

#### Core Components

**Global Load Balancer**
- Routes inference requests based on model availability, latency, and cost
- Implements intelligent request distribution algorithms
- Provides failover and redundancy across clusters
- Supports geographic optimization for reduced latency

**Cluster Heads (Regional Controllers)**
- Manage local worker node pools (10-50 nodes per cluster)
- Handle job scheduling, resource allocation, and load balancing
- Maintain cluster health monitoring and performance metrics
- Interface with global control plane for federation

**Worker Nodes**
- Execute AI inference workloads on diverse hardware configurations
- Report capabilities, availability, and performance metrics
- Support multiple model formats and inference engines
- Implement secure execution environments

**OpenRouter-Style API**
- RESTful API compatible with existing AI service integrations
- Standardized request/response formats for seamless adoption
- Authentication, rate limiting, and usage tracking
- Model discovery and capability querying

#### Scalability Targets
- **Phase 1:** 5-10 clusters, 100-500 worker nodes
- **Phase 2:** 50+ clusters, 1000+ worker nodes globally
- **Phase 3:** Enterprise-grade with 10,000+ nodes

---

## Cluster Management

### Mini-Cluster Architecture

Each cluster operates as a semi-autonomous unit with local intelligence and global coordination:

#### Cluster Head Responsibilities
- **Node Management:** Registration, health monitoring, capability assessment
- **Job Scheduling:** Optimal task assignment based on node capabilities and availability
- **Load Balancing:** Dynamic workload distribution to prevent bottlenecks
- **Resource Optimization:** Efficient utilization of available compute resources
- **Local Caching:** Model caching and optimization for frequently requested inference

#### Worker Node Lifecycle
1. **Discovery:** Node advertises capabilities to cluster head
2. **Registration:** Secure authentication and onboarding process
3. **Active Service:** Accepts and processes inference jobs
4. **Monitoring:** Continuous health and performance reporting
5. **Retirement:** Graceful removal when offline or deprecated

#### Usage Tracking & Billing

**Granular Metering**
- Per-request compute time tracking
- Memory and bandwidth utilization monitoring
- Model-specific resource consumption metrics
- Real-time cost calculation and reporting

**Anti-Fraud Measures**
- Personal GPU usage detection and filtering
- Suspicious activity pattern recognition
- Usage verification through multiple data points
- Economic incentives aligned with honest reporting

**Fair Compensation Model**
- Performance-based payment tiers
- Availability bonuses for consistent uptime
- Geographic premium for underserved regions
- Bulk pricing for high-volume providers

---

## Key Principles

### Security
- **Zero-Trust Architecture:** All communications encrypted and authenticated
- **Isolation:** Containerized workloads with resource limits and sandboxing
- **Access Control:** Role-based permissions with audit logging
- **Data Protection:** No persistent storage of user data on worker nodes

### Scalability
- **Horizontal Scaling:** Add clusters and nodes without architectural changes
- **Elastic Capacity:** Dynamic scaling based on demand patterns
- **Geographic Distribution:** Global presence for low-latency access
- **Protocol Efficiency:** Optimized communication protocols for high throughput

### Flexibility
- **Hardware Agnostic:** Support for diverse GPU types and configurations
- **Model Agnostic:** Compatible with multiple AI frameworks and model formats
- **Deployment Options:** Cloud, edge, hybrid, and on-premises configurations
- **Integration Friendly:** Standard APIs for easy adoption and migration

### Simplicity
- **One-Command Onboarding:** Minimal setup for resource providers
- **Transparent Pricing:** Clear, predictable cost structure
- **Self-Managing:** Automated operations with minimal manual intervention
- **Developer-Friendly:** Intuitive APIs and comprehensive documentation

---

## Next Steps

### Phase 1: Foundation Expansion (Q1 2024)
- **Cluster Scaling:** Expand test cluster to 20-30 nodes
- **Validator Onboarding:** Recruit 5-10 early adopters for testing
- **Monitoring Enhancement:** Implement comprehensive observability stack
- **API Development:** Build production-ready API layer
- **Federation Testing:** Multi-cluster coordination and failover testing

### Phase 2: Production Launch (Q2 2024)
- **Public Beta:** Limited public access with selected models
- **Payment Integration:** Implement billing and payment processing
- **Enterprise Features:** Advanced analytics, SLAs, and support tiers
- **Geographic Expansion:** Launch clusters in 3-5 global regions
- **Partnership Development:** Integration with AI service providers

### Phase 3: Scale & Optimize (Q3-Q4 2024)
- **Auto-Scaling:** Intelligent capacity management and optimization
- **Advanced Features:** Model fine-tuning, custom deployments
- **Enterprise Sales:** Direct sales to large organizations
- **Marketplace:** Self-service provider onboarding and management
- **AI Optimization:** ML-driven resource allocation and pricing

### Success Metrics
- **Node Count:** 500+ active worker nodes
- **Request Volume:** 1M+ inference requests per month
- **Provider Revenue:** $10K+ monthly payments to resource providers
- **User Adoption:** 100+ active enterprise customers
- **Global Presence:** 10+ regions with sub-100ms latency

---

## Architecture Diagrams

### Diagram 1: Current Proof of Concept

```mermaid
graph TB
    subgraph "Current PoC Architecture"
        User[User/Client] --> API[API Gateway]
        API --> Head[GCP Head Node<br/>Cluster Controller]
        
        Head --> Worker1[GCP Worker VM<br/>GPU Instance]
        Head --> Worker2[Mac Mini<br/>Personal Hardware]
        
        subgraph "Secure Network"
            Head -.->|Tailscale VPN| Worker2
            Head -.->|GCP Internal| Worker1
        end
        
        subgraph "Monitoring"
            Head --> Monitor[Heartbeat Monitor]
            Monitor --> Worker1
            Monitor --> Worker2
        end
        
        Worker1 --> Results[Inference Results]
        Worker2 --> Results
        Results --> API
    end
    
    style Head fill:#e1f5fe
    style Worker1 fill:#f3e5f5
    style Worker2 fill:#e8f5e8
    style Monitor fill:#fff3e0
```

### Diagram 2: Planned Multi-Cluster System

```mermaid
graph TB
    Users[Users/Clients] --> LB[Global Load Balancer<br/>+ API Gateway]
    
    LB --> Cluster1[Cluster Head 1<br/>US-West]
    LB --> Cluster2[Cluster Head 2<br/>US-East] 
    LB --> Cluster3[Cluster Head 3<br/>EU-Central]
    
    subgraph "Cluster 1 - US West"
        Cluster1 --> W1A[Worker Node A<br/>Cloud GPU]
        Cluster1 --> W1B[Worker Node B<br/>Edge Device]
        Cluster1 --> W1C[Worker Node C<br/>Personal GPU]
    end
    
    subgraph "Cluster 2 - US East"
        Cluster2 --> W2A[Worker Node A<br/>Enterprise GPU]
        Cluster2 --> W2B[Worker Node B<br/>Cloud Instance]
        Cluster2 --> W2C[Worker Node C<br/>Edge Server]
    end
    
    subgraph "Cluster 3 - EU Central"
        Cluster3 --> W3A[Worker Node A<br/>Data Center GPU]
        Cluster3 --> W3B[Worker Node B<br/>Personal Rig]
        Cluster3 --> W3C[Worker Node C<br/>Cloud VM]
    end
    
    subgraph "Global Services"
        LB --> Billing[Billing & Usage<br/>Tracking Service]
        LB --> Auth[Authentication<br/>& Authorization]
        LB --> Monitor[Global Monitoring<br/>& Analytics]
    end
    
    Billing --> Payment[Payment Processing]
    Monitor --> Dashboard[Management Dashboard]
    
    style LB fill:#e1f5fe
    style Cluster1 fill:#f3e5f5
    style Cluster2 fill:#f3e5f5
    style Cluster3 fill:#f3e5f5
    style Billing fill:#fff3e0
```

### Diagram 3: Node Onboarding Flow

```mermaid
sequenceDiagram
    participant Provider as GPU Provider
    participant Script as Onboarding Script
    participant VPN as VPN Service<br/>(Tailscale)
    participant Head as Cluster Head
    participant Global as Global Registry
    
    Provider->>Script: Run onboarding command
    Script->>Script: Install dependencies<br/>(Docker, NVIDIA drivers)
    Script->>VPN: Join VPN network
    VPN-->>Script: Network credentials
    
    Script->>Head: Register node capabilities
    Note over Script,Head: GPU specs, availability,<br/>performance benchmarks
    
    Head->>Global: Validate node registration
    Global-->>Head: Registration approved
    
    Head->>Script: Send configuration
    Note over Head,Script: Cluster settings,<br/>security certificates
    
    Script->>Script: Start worker agent
    Script->>Head: Node ready signal
    
    loop Continuous Operation
        Head->>Script: Health check
        Script-->>Head: Status + metrics
        Head->>Script: Job assignment
        Script-->>Head: Job results
    end
    
    Note over Provider,Global: Node now active in cluster<br/>and earning revenue
```

---

## Helper Scripts & Configuration

### Node Onboarding Script

```bash
#!/bin/bash
# GPT-Core.cloud Node Onboarding Script
# Usage: curl -fsSL https://gpt-core.cloud/install.sh | bash

set -e

echo "🚀 GPT-Core.cloud Node Onboarding"
echo "================================="

# Configuration
CLUSTER_HEAD_URL="${CLUSTER_HEAD_URL:-https://cluster.gpt-core.cloud}"
NODE_TYPE="${NODE_TYPE:-auto}"
TAILSCALE_AUTH_KEY="${TAILSCALE_AUTH_KEY}"

# Check prerequisites
check_prerequisites() {
    echo "📋 Checking prerequisites..."
    
    # Check for GPU
    if ! nvidia-smi &>/dev/null && ! rocm-smi &>/dev/null; then
        echo "⚠️  Warning: No GPU detected. Node will run in CPU-only mode."
    fi
    
    # Check Docker
    if ! command -v docker &>/dev/null; then
        echo "🐳 Installing Docker..."
        curl -fsSL https://get.docker.com | sh
        sudo usermod -aG docker $USER
    fi
    
    # Check available storage
    AVAILABLE_GB=$(df -BG . | awk 'NR==2 {print $4}' | sed 's/G//')
    if [ "$AVAILABLE_GB" -lt 50 ]; then
        echo "❌ Error: At least 50GB free space required"
        exit 1
    fi
    
    echo "✅ Prerequisites satisfied"
}

# Install Tailscale VPN
setup_vpn() {
    echo "🔐 Setting up VPN connection..."
    
    if [ -z "$TAILSCALE_AUTH_KEY" ]; then
        echo "❌ Error: TAILSCALE_AUTH_KEY environment variable required"
        echo "Get your auth key from: https://login.tailscale.com/admin/settings/keys"
        exit 1
    fi
    
    # Install Tailscale
    curl -fsSL https://tailscale.com/install.sh | sh
    
    # Connect to network
    sudo tailscale up --authkey=$TAILSCALE_AUTH_KEY --ssh
    
    # Get assigned IP
    TAILSCALE_IP=$(tailscale ip -4)
    echo "🌐 VPN IP assigned: $TAILSCALE_IP"
}

# Register with cluster head
register_node() {
    echo "📝 Registering with cluster head..."
    
    # Detect hardware capabilities
    GPU_INFO=$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader 2>/dev/null || echo "No NVIDIA GPU")
    CPU_CORES=$(nproc)
    MEMORY_GB=$(free -g | awk 'NR==2{print $2}')
    
    # Create registration payload
    cat > node_config.json << EOF
{
    "node_id": "$(hostname)-$(date +%s)",
    "tailscale_ip": "$TAILSCALE_IP",
    "capabilities": {
        "gpu_info": "$GPU_INFO",
        "cpu_cores": $CPU_CORES,
        "memory_gb": $MEMORY_GB,
        "node_type": "$NODE_TYPE"
    },
    "version": "1.0.0"
}
EOF
    
    # Register with cluster
    REGISTRATION_RESPONSE=$(curl -s -X POST \
        -H "Content-Type: application/json" \
        -d @node_config.json \
        "$CLUSTER_HEAD_URL/api/v1/nodes/register")
    
    if echo "$REGISTRATION_RESPONSE" | jq -e '.success' >/dev/null 2>&1; then
        echo "✅ Node registered successfully"
        NODE_TOKEN=$(echo "$REGISTRATION_RESPONSE" | jq -r '.token')
        CLUSTER_CONFIG=$(echo "$REGISTRATION_RESPONSE" | jq -r '.config')
    else
        echo "❌ Registration failed: $REGISTRATION_RESPONSE"
        exit 1
    fi
}

# Start worker agent
start_worker() {
    echo "🏃 Starting worker agent..."
    
    # Create worker configuration
    mkdir -p ~/.gptcore
    cat > ~/.gptcore/config.yaml << EOF
cluster_head: "$CLUSTER_HEAD_URL"
node_token: "$NODE_TOKEN"
tailscale_ip: "$TAILSCALE_IP"
work_dir: "/tmp/gptcore-work"
max_concurrent_jobs: 2
heartbeat_interval: 30
log_level: "info"
EOF
    
    # Pull and start worker container
    docker pull gptcore/worker:latest
    
    docker run -d \
        --name gptcore-worker \
        --restart unless-stopped \
        --gpus all \
        -v ~/.gptcore:/config \
        -v /tmp/gptcore-work:/work \
        -e GPTCORE_CONFIG=/config/config.yaml \
        gptcore/worker:latest
    
    echo "✅ Worker agent started successfully"
    echo "📊 View logs: docker logs -f gptcore-worker"
}

# Create systemd service for auto-restart
create_service() {
    echo "⚙️ Creating system service..."
    
    sudo tee /etc/systemd/system/gptcore-worker.service > /dev/null << EOF
[Unit]
Description=GPT-Core Worker Node
Requires=docker.service tailscaled.service
After=docker.service tailscaled.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/bin/docker start gptcore-worker
ExecStop=/usr/bin/docker stop gptcore-worker
TimeoutStartSec=0

[Install]
WantedBy=multi-user.target
EOF
    
    sudo systemctl enable gptcore-worker.service
    echo "✅ System service created"
}

# Main execution
main() {
    check_prerequisites
    setup_vpn
    register_node
    start_worker
    create_service
    
    echo ""
    echo "🎉 Node onboarding completed successfully!"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "📍 Node ID: $(jq -r '.node_id' node_config.json)"
    echo "🌐 VPN IP: $TAILSCALE_IP"
    echo "📊 Dashboard: $CLUSTER_HEAD_URL/dashboard"
    echo "💰 Earnings will be tracked and paid monthly"
    echo ""
    echo "🔧 Management commands:"
    echo "  Status:  docker logs gptcore-worker"
    echo "  Restart: sudo systemctl restart gptcore-worker"
    echo "  Remove:  curl -fsSL https://gpt-core.cloud/uninstall.sh | bash"
}

# Run main function
main "$@"
```

### Node Configuration Template

```yaml
# GPT-Core Worker Node Configuration
# Save as: ~/.gptcore/config.yaml

# Cluster connection settings
cluster_head: "https://cluster-us-west.gpt-core.cloud"
node_token: "your-secure-node-token-here"
tailscale_ip: "100.64.0.10"

# Node identification
node_id: "personal-gpu-001"
provider_id: "user@example.com"
region: "us-west-1"

# Hardware configuration
capabilities:
  gpu:
    - name: "NVIDIA RTX 4090"
      memory_gb: 24
      compute_capability: "8.9"
    - name: "NVIDIA RTX 3080"
      memory_gb: 10
      compute_capability: "8.6"
  cpu_cores: 16
  memory_gb: 64
  storage_gb: 1000
  network_gbps: 1

# Operational settings
runtime:
  work_dir: "/tmp/gptcore-work"
  max_concurrent_jobs: 3
  max_memory_per_job_gb: 20
  job_timeout_minutes: 30
  cleanup_interval_minutes: 60

# Monitoring and health
monitoring:
  heartbeat_interval_seconds: 30
  metrics_collection_interval_seconds: 60
  health_check_timeout_seconds: 10
  log_level: "info"
  enable_gpu_monitoring: true

# Security settings
security:
  enable_job_isolation: true
  max_model_size_gb: 50
  allowed_model_types: ["pytorch", "onnx", "tensorrt"]
  sandbox_enabled: true

# Economic settings
economics:
  min_price_per_hour: 0.50
  availability_hours:
    - start: "09:00"
      end: "17:00"
      days: ["monday", "tuesday", "wednesday", "thursday", "friday"]
  personal_usage_priority: true
  max_revenue_per_day: 50.00

# Advanced configuration
advanced:
  docker_image: "gptcore/worker:latest"
  model_cache_size_gb: 100
  enable_model_preloading: true
  network_optimization: true
  power_management: "performance"
```

### Example API Usage

```bash
#!/bin/bash
# GPT-Core.cloud API Examples

# Configuration
API_BASE="https://api.gpt-core.cloud/v1"
API_KEY="your-api-key-here"

# Example 1: List available models
echo "📋 Available Models:"
curl -H "Authorization: Bearer $API_KEY" \
     "$API_BASE/models" | jq '.models[] | {name, description, price_per_token}'

echo -e "\n" 

# Example 2: Text generation request
echo "💬 Text Generation Request:"
curl -X POST \
  -H "Authorization: Bearer $API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "llama-2-70b-chat",
    "messages": [
      {
        "role": "user", 
        "content": "Explain quantum computing in simple terms"
      }
    ],
    "max_tokens": 500,
    "temperature": 0.7,
    "stream": false
  }' \
  "$API_BASE/chat/completions" | jq '.choices[0].message.content'

echo -e "\n"

# Example 3: Check account usage and billing
echo "💰 Account Usage:"
curl -H "Authorization: Bearer $API_KEY" \
     "$API_BASE/account/usage" | jq '{
       current_month_cost, 
       tokens_used, 
       requests_made,
       top_models: .usage_by_model[0:3]
     }'

echo -e "\n"

# Example 4: Stream response example
echo "🌊 Streaming Response:"
curl -X POST \
  -H "Authorization: Bearer $API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [{"role": "user", "content": "Count to 10"}],
    "stream": true
  }' \
  "$API_BASE/chat/completions" \
  --no-buffer

echo -e "\n"

# Example 5: Model-specific inference (image generation)
echo "🎨 Image Generation:"
curl -X POST \
  -H "Authorization: Bearer $API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "stable-diffusion-xl",
    "prompt": "A futuristic data center with glowing servers",
    "size": "1024x1024",
    "quality": "hd",
    "n": 1
  }' \
  "$API_BASE/images/generations" | jq '.data[0].url'

# Example 6: Batch processing
echo "📦 Batch Request:"
curl -X POST \
  -H "Authorization: Bearer $API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-4",
    "requests": [
      {
        "custom_id": "request-1",
        "method": "POST",
        "url": "/v1/chat/completions",
        "body": {
          "messages": [{"role": "user", "content": "What is AI?"}],
          "max_tokens": 100
        }
      },
      {
        "custom_id": "request-2", 
        "method": "POST",
        "url": "/v1/chat/completions",
        "body": {
          "messages": [{"role": "user", "content": "What is ML?"}],
          "max_tokens": 100
        }
      }
    ]
  }' \
  "$API_BASE/batches"

# Example 7: Real-time cluster status
echo "🔍 Cluster Status:"
curl -H "Authorization: Bearer $API_KEY" \
     "$API_BASE/status" | jq '{
       total_nodes: .cluster_stats.total_nodes,
       available_nodes: .cluster_stats.available_nodes,
       current_load: .cluster_stats.current_load_percent,
       avg_response_time_ms: .performance.avg_response_time_ms,
       uptime_percent: .performance.uptime_percent
     }'
```

---

*This document serves as a comprehensive technical blueprint for GPT-Core.cloud's distributed cluster architecture. It demonstrates both our current progress and future vision, providing stakeholders with clear insight into the platform's potential for scaling GPU compute democratization.*