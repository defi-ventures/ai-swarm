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