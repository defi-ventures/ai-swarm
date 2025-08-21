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