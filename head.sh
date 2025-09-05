#!/bin/bash
set -e

PYTHON_VERSION="3.12.3"
RAY_VERSION="2.48.0"

# Create venv
if [ ! -d "ray-venv" ]; then
    python$PYTHON_VERSION -m venv ray-venv
fi
source ray-venv/bin/activate
pip install --upgrade pip
pip install ray==$RAY_VERSION

# Detect resources
TOTAL_CPUS=$(nproc)
TOTAL_GPUS=$(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | wc -l || echo 0)

echo "Detected resources:"
echo "  CPUs: $TOTAL_CPUS"
echo "  GPUs: $TOTAL_GPUS"

# Ask user how many to allocate
read -p "Enter number of CPUs to allocate to Ray head (<= $TOTAL_CPUS): " CPUS
CPUS=${CPUS:-$TOTAL_CPUS}

if [ $TOTAL_GPUS -gt 0 ]; then
  read -p "Enter number of GPUs to allocate to Ray head (<= $TOTAL_GPUS): " GPUS
  GPUS=${GPUS:-$TOTAL_GPUS}
else
  GPUS=0
fi

# Start Ray head with dashboard
ray start --head \
  --num-cpus=$CPUS \
  --num-gpus=$GPUS \
  --port=6379 \
  --ray-client-server-port=10001 \
  --dashboard-host=0.0.0.0 \
  --dashboard-port=8265 \
  --system-config='{"raylet_heartbeat_timeout_milliseconds":60000, "raylet_heartbeat_period_milliseconds":2000}'

echo "Ray head started!"
echo "Use this VPN IP for workers: $(hostname -I | awk '{print $1}'):6379"
echo "Dashboard available at: http://$(hostname -I | awk '{print $1}'):8265"
