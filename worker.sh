#!/bin/bash
set -e

HEAD_ADDRESS=$1   # e.g. 10.8.0.1:6379 (VPN IP of head)
PYTHON_VERSION="3.12.3"
RAY_VERSION="2.48.0"

if [ -z "$HEAD_ADDRESS" ]; then
    echo "Usage: ./start_worker.sh <head-node-ip:6379>"
    exit 1
fi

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

# Ask how many to give
read -p "Enter number of CPUs to contribute (<= $TOTAL_CPUS): " CPUS
CPUS=${CPUS:-$TOTAL_CPUS}

if [ $TOTAL_GPUS -gt 0 ]; then
  read -p "Enter number of GPUs to contribute (<= $TOTAL_GPUS): " GPUS
  GPUS=${GPUS:-$TOTAL_GPUS}
else
  GPUS=0
fi

# Check latency to head
HOST=$(echo $HEAD_ADDRESS | cut -d: -f1)
ping -c 3 $HOST > ping.txt
LATENCY=$(awk -F'/' 'END{print $5}' ping.txt | cut -d. -f1)

if [ -z "$LATENCY" ]; then
  echo "Could not measure latency. Exiting."
  exit 1
fi

if [ "$LATENCY" -gt 2000 ]; then
    echo "Latency too high (${LATENCY}ms). Worker will not join cluster."
    deactivate
    exit 1
fi

# Classify latency tier
if [ "$LATENCY" -lt 150 ]; then
    LAT_RES="low_latency"
elif [ "$LATENCY" -lt 500 ]; then
    LAT_RES="medium_latency"
else
    LAT_RES="high_latency"
fi

# Start worker
ray start --address=$HEAD_ADDRESS --num-cpus=$CPUS --num-gpus=$GPUS --resources="{\"$LAT_RES\": 1}"

echo "Worker joined cluster at $HEAD_ADDRESS"
echo "Contributed: $CPUS CPUs, $GPUS GPUs, resource=$LAT_RES (lat=${LATENCY}ms)"
