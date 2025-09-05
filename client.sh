#!/bin/bash
set -e

HEAD_IP=$1
PYTHON_VERSION="3.12.3"
RAY_VERSION="2.48.0"

if [ -z "$HEAD_IP" ]; then
    echo "Usage: ./client_submit.sh <head-node-ip>"
    exit 1
fi

# Create venv
if [ ! -d "ray-venv" ]; then
    python$PYTHON_VERSION -m venv ray-venv
fi
source ray-venv/bin/activate
pip install --upgrade pip
pip install ray==$RAY_VERSION

# Test job
python - <<EOF
import ray

ray.init(address="ray://$HEAD_IP:10001")

@ray.remote
def compute(x):
    import time
    time.sleep(2)
    return f"Task {x} done"

print("Submitting tasks...")
results = ray.get([compute.remote(i) for i in range(10)])
print("Results:", results)

print(f"Check dashboard: http://$HEAD_IP:8265")
EOF
