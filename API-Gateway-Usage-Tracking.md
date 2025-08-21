# API Gateway & Usage Tracking Architecture

## Executive Summary

**Objective:** Design and implement a production-grade API gateway with comprehensive usage tracking, billing, and analytics capabilities that scales from current 3-node setup to global blockchain network.

**Key Components:**
- Intelligent request routing and load balancing
- Real-time usage tracking and billing
- Advanced analytics and fraud detection
- Blockchain integration readiness

---

## API Gateway Architecture

### High-Level System Design
```mermaid
graph TB
    subgraph "External Interface"
        USERS[API Users] --> CF[Cloudflare CDN]
        APPS[Web Apps] --> CF
        MOBILE[Mobile Apps] --> CF
    end
    
    subgraph "API Gateway Layer"
        CF --> LB[Load Balancer<br/>HAProxy/NGINX]
        LB --> KONG[Kong Gateway<br/>API Management]
        KONG --> AUTH[Auth Service<br/>JWT/OAuth]
        KONG --> RATE[Rate Limiter<br/>Redis-based]
        KONG --> METRICS[Metrics Collector<br/>Prometheus]
    end
    
    subgraph "Request Processing"
        KONG --> ROUTER[Intelligent Router]
        ROUTER --> QUEUE[Job Queue<br/>Apache Kafka]
        QUEUE --> SCHEDULER[Job Scheduler]
        SCHEDULER --> REGIONAL[Regional Clusters]
    end
    
    subgraph "Data Pipeline"
        METRICS --> STREAM[Event Stream<br/>Apache Kafka]
        STREAM --> ANALYTICS[Real-time Analytics<br/>Apache Flink]
        STREAM --> BILLING[Billing Engine<br/>Custom Service]
        ANALYTICS --> DASHBOARD[Analytics Dashboard]
        BILLING --> PAYMENT[Payment Processing]
    end
    
    subgraph "Storage Layer"
        BILLING --> POSTGRES[(PostgreSQL<br/>Billing Data)]
        ANALYTICS --> CLICKHOUSE[(ClickHouse<br/>Time Series)]
        AUTH --> REDIS[(Redis<br/>Sessions)]
        ROUTER --> CACHE[(Redis<br/>Route Cache)]
    end
```

### Kong Gateway Configuration
```yaml
# Kong Gateway Configuration for GPT-Core
apiVersion: configuration.konghq.com/v1
kind: KongPlugin
metadata:
  name: gptcore-auth
plugin: jwt
config:
  claims_to_verify:
    - exp
    - sub
  key_claim_name: sub
  secret_is_base64: false

---
apiVersion: configuration.konghq.com/v1
kind: KongPlugin
metadata:
  name: gptcore-rate-limiting
plugin: rate-limiting
config:
  minute: 1000
  hour: 10000
  day: 100000
  policy: redis
  redis_host: redis-cluster.gptcore.svc.cluster.local
  redis_port: 6379
  redis_password: ${REDIS_PASSWORD}
  fault_tolerant: true

---
apiVersion: configuration.konghq.com/v1
kind: KongPlugin
metadata:
  name: gptcore-prometheus
plugin: prometheus
config:
  per_consumer: true
  status_code_metrics: true
  latency_metrics: true
  bandwidth_metrics: true

---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: gptcore-api
  annotations:
    konghq.com/plugins: gptcore-auth,gptcore-rate-limiting,gptcore-prometheus
    konghq.com/protocols: https
    konghq.com/https-redirect-status-code: "301"
spec:
  tls:
  - hosts:
    - api.gpt-core.cloud
    secretName: gptcore-tls
  rules:
  - host: api.gpt-core.cloud
    http:
      paths:
      - path: /v1
        pathType: Prefix
        backend:
          service:
            name: gptcore-api-service
            port:
              number: 8080
```

### Intelligent Request Router
```python
class IntelligentRequestRouter:
    def __init__(self):
        self.regional_managers = {}
        self.model_registry = ModelRegistry()
        self.performance_tracker = PerformanceTracker()
        self.cost_optimizer = CostOptimizer()
        self.cache = RedisCache()
    
    async def route_request(self, request: APIRequest, user_context: UserContext) -> RoutingDecision:
        """
        Intelligent request routing based on multiple factors:
        - Geographic proximity
        - Model availability
        - Current load
        - Cost optimization
        - User preferences
        - SLA requirements
        """
        
        # Parse request requirements
        model_name = request.model
        max_tokens = request.max_tokens
        priority = user_context.tier_priority
        cost_preference = user_context.cost_preference
        latency_requirement = user_context.sla.max_latency_ms
        
        # Check cache for recent routing decisions
        cache_key = f"route:{user_context.user_id}:{model_name}:{priority}"
        cached_route = await self.cache.get(cache_key)
        
        if cached_route and await self.is_route_still_valid(cached_route):
            return cached_route
        
        # Get available regions with the required model
        available_regions = await self.get_regions_with_model(model_name)
        
        if not available_regions:
            raise ModelNotAvailableError(f"Model {model_name} not available in any region")
        
        # Score each available region
        region_scores = {}
        for region in available_regions:
            score = await self.calculate_region_score(
                region, user_context, request, latency_requirement
            )
            region_scores[region.id] = score
        
        # Select optimal region
        optimal_region = max(region_scores, key=region_scores.get)
        
        # Create routing decision
        routing_decision = RoutingDecision(
            region_id=optimal_region,
            model_name=model_name,
            estimated_latency=region_scores[optimal_region]["latency"],
            estimated_cost=region_scores[optimal_region]["cost"],
            queue_position=region_scores[optimal_region]["queue_position"],
            confidence_score=region_scores[optimal_region]["confidence"]
        )
        
        # Cache the decision
        await self.cache.set(cache_key, routing_decision, ttl=300)  # 5 minute cache
        
        return routing_decision
    
    async def calculate_region_score(self, region, user_context, request, latency_requirement):
        """Calculate composite score for region selection"""
        
        # Get real-time region metrics
        metrics = await region.get_current_metrics()
        
        # Geographic/latency score (0-100)
        user_location = await self.get_user_location(user_context)
        estimated_latency = await self.estimate_latency(user_location, region.location)
        latency_score = max(0, 100 - (estimated_latency / latency_requirement * 100))
        
        # Load balancing score (0-100)
        current_load = metrics.cpu_utilization
        queue_depth = metrics.job_queue_depth
        load_score = max(0, 100 - current_load - (queue_depth * 5))
        
        # Model availability score (0-100)
        model_cached = request.model in metrics.cached_models
        model_score = 100 if model_cached else 60  # Penalty for uncached models
        
        # Cost optimization score (0-100)
        estimated_cost = await self.cost_optimizer.estimate_cost(
            region, request.model, request.max_tokens
        )
        user_budget = user_context.daily_budget_remaining
        cost_score = 100 if estimated_cost <= user_budget else 0
        
        # Reliability score (0-100)
        reliability_score = metrics.success_rate
        
        # SLA compliance score (0-100)
        sla_score = 100 if metrics.avg_response_time <= user_context.sla.max_latency_ms else 50
        
        # Weighted composite score
        weights = self.get_scoring_weights(user_context.cost_preference)
        
        total_score = (
            latency_score * weights["latency"] +
            load_score * weights["load"] +
            model_score * weights["model"] +
            cost_score * weights["cost"] +
            reliability_score * weights["reliability"] +
            sla_score * weights["sla"]
        )
        
        return {
            "total_score": total_score,
            "latency": estimated_latency,
            "cost": estimated_cost,
            "queue_position": queue_depth,
            "confidence": min(100, total_score + reliability_score) / 100
        }
    
    def get_scoring_weights(self, cost_preference):
        """Get scoring weights based on user preferences"""
        
        if cost_preference == "lowest_cost":
            return {
                "latency": 0.15,
                "load": 0.20,
                "model": 0.15,
                "cost": 0.35,
                "reliability": 0.10,
                "sla": 0.05
            }
        elif cost_preference == "lowest_latency":
            return {
                "latency": 0.40,
                "load": 0.25,
                "model": 0.15,
                "cost": 0.05,
                "reliability": 0.10,
                "sla": 0.05
            }
        else:  # balanced
            return {
                "latency": 0.25,
                "load": 0.20,
                "model": 0.20,
                "cost": 0.15,
                "reliability": 0.15,
                "sla": 0.05
            }
```

---

## Real-Time Usage Tracking System

### Event-Driven Architecture
```mermaid
sequenceDiagram
    participant Client as API Client
    participant Gateway as API Gateway
    participant Router as Request Router
    participant Worker as Worker Node
    participant Kafka as Event Stream
    participant Analytics as Analytics Engine
    participant Billing as Billing Engine
    participant DB as Database
    
    Client->>Gateway: API Request
    Gateway->>Kafka: Log request_started event
    Gateway->>Router: Route request
    Router->>Worker: Execute job
    
    Worker->>Kafka: Log job_progress events
    Worker->>Router: Job completed
    Router->>Gateway: Return response
    Gateway->>Kafka: Log request_completed event
    Gateway->>Client: API Response
    
    Kafka->>Analytics: Process events
    Kafka->>Billing: Process billing events
    
    Analytics->>DB: Store aggregated metrics
    Billing->>DB: Store usage records
    
    Note over Analytics: Real-time dashboards
    Note over Billing: Usage-based billing
```

### Usage Event Schema
```python
from dataclasses import dataclass
from enum import Enum
from typing import Optional, Dict, Any
import time

class EventType(Enum):
    REQUEST_STARTED = "request_started"
    REQUEST_COMPLETED = "request_completed"
    REQUEST_FAILED = "request_failed"
    JOB_QUEUED = "job_queued"
    JOB_STARTED = "job_started"
    JOB_COMPLETED = "job_completed"
    JOB_FAILED = "job_failed"
    PROVIDER_ONLINE = "provider_online"
    PROVIDER_OFFLINE = "provider_offline"

@dataclass
class UsageEvent:
    # Event metadata
    event_id: str
    event_type: EventType
    timestamp: float
    request_id: str
    
    # User information
    user_id: str
    user_tier: str
    api_key_id: str
    
    # Request details
    model_name: str
    endpoint: str
    method: str
    
    # Resource consumption
    tokens_processed: Optional[int] = None
    compute_time_ms: Optional[int] = None
    memory_used_mb: Optional[float] = None
    bandwidth_bytes: Optional[int] = None
    
    # Geographic and routing
    user_region: Optional[str] = None
    processing_region: str
    provider_id: Optional[str] = None
    node_id: Optional[str] = None
    
    # Performance metrics
    latency_ms: Optional[int] = None
    queue_time_ms: Optional[int] = None
    processing_time_ms: Optional[int] = None
    
    # Cost and billing
    estimated_cost_usd: Optional[float] = None
    provider_earning_usd: Optional[float] = None
    platform_fee_usd: Optional[float] = None
    
    # Status and error information
    status_code: Optional[int] = None
    error_message: Optional[str] = None
    retry_count: Optional[int] = None
    
    # Additional context
    metadata: Dict[str, Any] = None
    
    def to_dict(self) -> Dict[str, Any]:
        """Convert event to dictionary for serialization"""
        return {
            "event_id": self.event_id,
            "event_type": self.event_type.value,
            "timestamp": self.timestamp,
            "request_id": self.request_id,
            "user_id": self.user_id,
            "user_tier": self.user_tier,
            "api_key_id": self.api_key_id,
            "model_name": self.model_name,
            "endpoint": self.endpoint,
            "method": self.method,
            "tokens_processed": self.tokens_processed,
            "compute_time_ms": self.compute_time_ms,
            "memory_used_mb": self.memory_used_mb,
            "bandwidth_bytes": self.bandwidth_bytes,
            "user_region": self.user_region,
            "processing_region": self.processing_region,
            "provider_id": self.provider_id,
            "node_id": self.node_id,
            "latency_ms": self.latency_ms,
            "queue_time_ms": self.queue_time_ms,
            "processing_time_ms": self.processing_time_ms,
            "estimated_cost_usd": self.estimated_cost_usd,
            "provider_earning_usd": self.provider_earning_usd,
            "platform_fee_usd": self.platform_fee_usd,
            "status_code": self.status_code,
            "error_message": self.error_message,
            "retry_count": self.retry_count,
            "metadata": self.metadata or {}
        }

class UsageTracker:
    def __init__(self):
        self.kafka_producer = KafkaProducer(
            bootstrap_servers=['kafka-cluster:9092'],
            value_serializer=lambda v: json.dumps(v).encode('utf-8')
        )
        self.redis_client = redis.Redis(host='redis-cluster', port=6379)
        
    async def track_event(self, event: UsageEvent):
        """Track a usage event through the data pipeline"""
        
        # Validate event
        self.validate_event(event)
        
        # Enrich event with additional metadata
        enriched_event = await self.enrich_event(event)
        
        # Send to Kafka for real-time processing
        await self.send_to_kafka(enriched_event)
        
        # Update real-time counters in Redis
        await self.update_real_time_metrics(enriched_event)
        
        # Trigger immediate billing calculation if completed event
        if event.event_type == EventType.REQUEST_COMPLETED:
            await self.trigger_billing_calculation(enriched_event)
    
    async def enrich_event(self, event: UsageEvent) -> UsageEvent:
        """Enrich event with additional context"""
        
        # Add geographic information
        if not event.user_region:
            event.user_region = await self.get_user_region(event.user_id)
        
        # Add cost estimates
        if event.tokens_processed and not event.estimated_cost_usd:
            event.estimated_cost_usd = await self.calculate_cost_estimate(
                event.model_name, event.tokens_processed, event.processing_region
            )
        
        # Add provider information
        if event.node_id and not event.provider_id:
            event.provider_id = await self.get_provider_for_node(event.node_id)
        
        return event
    
    async def update_real_time_metrics(self, event: UsageEvent):
        """Update real-time metrics in Redis"""
        
        current_hour = int(time.time() // 3600)
        
        # Update user metrics
        user_key = f"user_metrics:{event.user_id}:{current_hour}"
        await self.redis_client.hincrby(user_key, "request_count", 1)
        
        if event.tokens_processed:
            await self.redis_client.hincrby(user_key, "tokens_processed", event.tokens_processed)
        
        if event.estimated_cost_usd:
            await self.redis_client.hincrbyfloat(user_key, "estimated_cost", event.estimated_cost_usd)
        
        # Set expiration for hourly metrics
        await self.redis_client.expire(user_key, 7 * 24 * 3600)  # 7 days
        
        # Update global metrics
        global_key = f"global_metrics:{current_hour}"
        await self.redis_client.hincrby(global_key, "total_requests", 1)
        
        if event.tokens_processed:
            await self.redis_client.hincrby(global_key, "total_tokens", event.tokens_processed)
        
        # Update model-specific metrics
        model_key = f"model_metrics:{event.model_name}:{current_hour}"
        await self.redis_client.hincrby(model_key, "request_count", 1)
        
        if event.latency_ms:
            await self.redis_client.hincrbyfloat(model_key, "total_latency", event.latency_ms)
        
        # Update regional metrics
        region_key = f"region_metrics:{event.processing_region}:{current_hour}"
        await self.redis_client.hincrby(region_key, "requests_processed", 1)
```

---

## Advanced Analytics Engine

### Real-Time Analytics Pipeline
```python
class RealTimeAnalyticsEngine:
    def __init__(self):
        self.flink_env = StreamExecutionEnvironment.get_execution_environment()
        self.kafka_source = KafkaSource.builder() \
            .set_bootstrap_servers("kafka-cluster:9092") \
            .set_topics("usage-events") \
            .set_group_id("analytics-engine") \
            .build()
        
        self.clickhouse_sink = ClickHouseSink(
            host="clickhouse-cluster",
            database="gptcore_analytics",
            table="usage_events"
        )
    
    def setup_analytics_pipeline(self):
        """Setup real-time analytics processing pipeline"""
        
        # Create event stream
        event_stream = self.flink_env.from_source(
            self.kafka_source,
            WatermarkStrategy.no_watermarks(),
            "usage-events"
        )
        
        # Parse and validate events
        parsed_events = event_stream.map(self.parse_usage_event)
        
        # Create multiple analytics streams
        
        # 1. User analytics (5-minute windows)
        user_analytics = self.create_user_analytics_stream(parsed_events)
        
        # 2. Model performance analytics (1-minute windows)
        model_analytics = self.create_model_analytics_stream(parsed_events)
        
        # 3. Regional performance analytics (1-minute windows)
        regional_analytics = self.create_regional_analytics_stream(parsed_events)
        
        # 4. Provider analytics (10-minute windows)
        provider_analytics = self.create_provider_analytics_stream(parsed_events)
        
        # 5. Fraud detection analytics (real-time)
        fraud_alerts = self.create_fraud_detection_stream(parsed_events)
        
        # Sink all streams to appropriate destinations
        user_analytics.sink_to(self.clickhouse_sink)
        model_analytics.sink_to(self.clickhouse_sink)
        regional_analytics.sink_to(self.clickhouse_sink)
        provider_analytics.sink_to(self.clickhouse_sink)
        fraud_alerts.sink_to(self.create_alert_sink())
        
        return self.flink_env.execute("GPT-Core Analytics Pipeline")
    
    def create_user_analytics_stream(self, event_stream):
        """Create user-focused analytics stream"""
        
        return event_stream \
            .key_by(lambda event: event.user_id) \
            .window(TumblingEventTimeWindows.of(Time.minutes(5))) \
            .aggregate(UserAnalyticsAggregator()) \
            .map(self.format_user_analytics)
    
    def create_model_analytics_stream(self, event_stream):
        """Create model performance analytics stream"""
        
        return event_stream \
            .filter(lambda event: event.event_type == EventType.REQUEST_COMPLETED) \
            .key_by(lambda event: event.model_name) \
            .window(TumblingEventTimeWindows.of(Time.minutes(1))) \
            .aggregate(ModelPerformanceAggregator()) \
            .map(self.format_model_analytics)
    
    def create_fraud_detection_stream(self, event_stream):
        """Create real-time fraud detection stream"""
        
        return event_stream \
            .key_by(lambda event: event.user_id) \
            .process(FraudDetectionProcessor()) \
            .filter(lambda alert: alert.risk_score > 0.8)

class UserAnalyticsAggregator(AggregateFunction):
    """Aggregate user analytics over time windows"""
    
    def create_accumulator(self):
        return {
            "user_id": None,
            "request_count": 0,
            "total_tokens": 0,
            "total_cost": 0.0,
            "total_latency": 0,
            "error_count": 0,
            "unique_models": set(),
            "start_time": None,
            "end_time": None
        }
    
    def add(self, accumulator, event):
        accumulator["user_id"] = event.user_id
        accumulator["request_count"] += 1
        
        if event.tokens_processed:
            accumulator["total_tokens"] += event.tokens_processed
        
        if event.estimated_cost_usd:
            accumulator["total_cost"] += event.estimated_cost_usd
        
        if event.latency_ms:
            accumulator["total_latency"] += event.latency_ms
        
        if event.status_code and event.status_code >= 400:
            accumulator["error_count"] += 1
        
        accumulator["unique_models"].add(event.model_name)
        
        if not accumulator["start_time"]:
            accumulator["start_time"] = event.timestamp
        accumulator["end_time"] = event.timestamp
        
        return accumulator
    
    def get_result(self, accumulator):
        return UserAnalytics(
            user_id=accumulator["user_id"],
            time_window_start=accumulator["start_time"],
            time_window_end=accumulator["end_time"],
            request_count=accumulator["request_count"],
            total_tokens=accumulator["total_tokens"],
            total_cost_usd=accumulator["total_cost"],
            average_latency_ms=accumulator["total_latency"] / max(1, accumulator["request_count"]),
            error_rate=accumulator["error_count"] / max(1, accumulator["request_count"]),
            unique_models_used=len(accumulator["unique_models"]),
            models_used=list(accumulator["unique_models"])
        )
    
    def merge(self, acc1, acc2):
        return {
            "user_id": acc1["user_id"] or acc2["user_id"],
            "request_count": acc1["request_count"] + acc2["request_count"],
            "total_tokens": acc1["total_tokens"] + acc2["total_tokens"],
            "total_cost": acc1["total_cost"] + acc2["total_cost"],
            "total_latency": acc1["total_latency"] + acc2["total_latency"],
            "error_count": acc1["error_count"] + acc2["error_count"],
            "unique_models": acc1["unique_models"].union(acc2["unique_models"]),
            "start_time": min(acc1["start_time"] or float('inf'), acc2["start_time"] or float('inf')),
            "end_time": max(acc1["end_time"] or 0, acc2["end_time"] or 0)
        }
```

---

## Billing Engine Architecture

### Usage-Based Billing System
```python
class AdvancedBillingEngine:
    def __init__(self):
        self.pricing_engine = DynamicPricingEngine()
        self.payment_processor = PaymentProcessor()
        self.invoice_generator = InvoiceGenerator()
        self.fraud_detector = FraudDetector()
        self.blockchain_integration = BlockchainBilling()
    
    async def process_usage_event(self, event: UsageEvent):
        """Process individual usage events for billing"""
        
        # Skip if not a billable event
        if not self.is_billable_event(event):
            return
        
        # Fraud detection
        fraud_risk = await self.fraud_detector.assess_event(event)
        if fraud_risk.risk_score > 0.9:
            await self.handle_fraud_alert(event, fraud_risk)
            return
        
        # Calculate costs
        cost_breakdown = await self.calculate_event_cost(event)
        
        # Create billing record
        billing_record = BillingRecord(
            event_id=event.event_id,
            user_id=event.user_id,
            provider_id=event.provider_id,
            timestamp=event.timestamp,
            cost_breakdown=cost_breakdown,
            fraud_score=fraud_risk.risk_score
        )
        
        # Store billing record
        await self.store_billing_record(billing_record)
        
        # Update user balance
        await self.update_user_balance(event.user_id, cost_breakdown.user_cost)
        
        # Update provider earnings
        if event.provider_id:
            await self.update_provider_earnings(event.provider_id, cost_breakdown.provider_earning)
        
        # Check for billing thresholds
        await self.check_billing_thresholds(event.user_id)
    
    async def calculate_event_cost(self, event: UsageEvent) -> CostBreakdown:
        """Calculate comprehensive cost breakdown for an event"""
        
        # Base model pricing
        base_cost = await self.pricing_engine.get_base_cost(
            model=event.model_name,
            tokens=event.tokens_processed,
            region=event.processing_region
        )
        
        # Dynamic pricing adjustments
        dynamic_multiplier = await self.pricing_engine.get_dynamic_multiplier(
            model=event.model_name,
            region=event.processing_region,
            time=event.timestamp,
            load=await self.get_current_load(event.processing_region)
        )
        
        # User tier discounts
        user_discount = await self.get_user_discount(event.user_id, event.user_tier)
        
        # Calculate final costs
        adjusted_cost = base_cost * dynamic_multiplier * (1 - user_discount)
        
        # Platform fee structure
        platform_fee_rate = await self.get_platform_fee_rate(event.user_tier)
        platform_fee = adjusted_cost * platform_fee_rate
        
        # Provider earning (remainder after platform fee)
        provider_earning = adjusted_cost - platform_fee
        
        # Additional fees (network, processing, etc.)
        additional_fees = await self.calculate_additional_fees(event)
        
        # Total user cost
        total_user_cost = adjusted_cost + additional_fees
        
        return CostBreakdown(
            base_cost=base_cost,
            dynamic_multiplier=dynamic_multiplier,
            user_discount=user_discount,
            platform_fee=platform_fee,
            provider_earning=provider_earning,
            additional_fees=additional_fees,
            total_user_cost=total_user_cost,
            currency="USD",
            breakdown_details={
                "model_cost_per_token": base_cost / max(1, event.tokens_processed),
                "regional_multiplier": dynamic_multiplier,
                "time_of_day_multiplier": await self.get_time_multiplier(event.timestamp),
                "load_multiplier": await self.get_load_multiplier(event.processing_region),
                "user_tier": event.user_tier,
                "discount_applied": user_discount
            }
        )

class DynamicPricingEngine:
    def __init__(self):
        self.ml_predictor = PricingMLPredictor()
        self.market_analyzer = MarketAnalyzer()
        self.demand_forecaster = DemandForecaster()
    
    async def get_dynamic_multiplier(self, model, region, time, load):
        """Calculate dynamic pricing multiplier based on multiple factors"""
        
        # Time-based pricing (peak hours cost more)
        time_multiplier = self.calculate_time_multiplier(time)
        
        # Load-based pricing (high load = higher prices)
        load_multiplier = self.calculate_load_multiplier(load)
        
        # Demand-based pricing (ML prediction)
        demand_multiplier = await self.ml_predictor.predict_demand_multiplier(
            model=model,
            region=region,
            hour_of_day=datetime.fromtimestamp(time).hour,
            day_of_week=datetime.fromtimestamp(time).weekday()
        )
        
        # Market competition analysis
        competition_multiplier = await self.market_analyzer.get_competition_multiplier(model)
        
        # Combine all multipliers (with bounds)
        total_multiplier = (
            time_multiplier * 0.3 +
            load_multiplier * 0.3 +
            demand_multiplier * 0.3 +
            competition_multiplier * 0.1
        )
        
        # Apply bounds (0.5x to 3.0x)
        return max(0.5, min(3.0, total_multiplier))
    
    def calculate_time_multiplier(self, timestamp):
        """Calculate time-based pricing multiplier"""
        dt = datetime.fromtimestamp(timestamp)
        hour = dt.hour
        day_of_week = dt.weekday()
        
        # Peak hours (9 AM - 6 PM weekdays): 1.2x
        # Off-peak hours (6 PM - 9 AM weekdays): 0.9x
        # Weekend: 0.8x
        
        if day_of_week >= 5:  # Weekend
            return 0.8
        elif 9 <= hour <= 18:  # Peak hours
            return 1.2
        else:  # Off-peak hours
            return 0.9
    
    def calculate_load_multiplier(self, current_load_percentage):
        """Calculate load-based pricing multiplier"""
        # Linear scaling based on load
        # 0-50% load: 0.9x
        # 50-80% load: 1.0x
        # 80-95% load: 1.5x
        # 95%+ load: 2.0x
        
        if current_load_percentage <= 50:
            return 0.9
        elif current_load_percentage <= 80:
            return 1.0 + (current_load_percentage - 50) * 0.01 / 30  # Linear scale to 1.1x
        elif current_load_percentage <= 95:
            return 1.1 + (current_load_percentage - 80) * 0.4 / 15   # Linear scale to 1.5x
        else:
            return min(2.0, 1.5 + (current_load_percentage - 95) * 0.5 / 5)  # Cap at 2.0x
```

---

## Fraud Detection & Security

### Multi-Layered Fraud Detection
```python
class ComprehensiveFraudDetector:
    def __init__(self):
        self.ml_models = {
            "velocity_detector": VelocityAnomalyDetector(),
            "pattern_detector": UsagePatternDetector(),
            "geographic_detector": GeographicAnomalyDetector(),
            "self_dealing_detector": SelfDealingDetector(),
            "bot_detector": BotDetector()
        }
        self.risk_scorer = RiskScorer()
        self.alert_manager = AlertManager()
    
    async def assess_event(self, event: UsageEvent) -> FraudRisk:
        """Comprehensive fraud assessment for usage events"""
        
        # Run all fraud detection models
        risk_signals = {}
        
        for detector_name, detector in self.ml_models.items():
            try:
                signal = await detector.analyze(event)
                risk_signals[detector_name] = signal
            except Exception as e:
                logger.warning(f"Fraud detector {detector_name} failed: {e}")
                risk_signals[detector_name] = FraudSignal(score=0.0, confidence=0.0)
        
        # Calculate composite risk score
        composite_risk = await self.risk_scorer.calculate_composite_score(risk_signals)
        
        # Generate fraud risk assessment
        fraud_risk = FraudRisk(
            event_id=event.event_id,
            user_id=event.user_id,
            risk_score=composite_risk.score,
            confidence=composite_risk.confidence,
            risk_factors=composite_risk.risk_factors,
            recommended_action=composite_risk.recommended_action,
            timestamp=time.time()
        )
        
        # Trigger alerts for high-risk events
        if fraud_risk.risk_score > 0.8:
            await self.alert_manager.send_fraud_alert(fraud_risk)
        
        return fraud_risk
    
class SelfDealingDetector:
    """Detect users using their own resources to generate fake revenue"""
    
    def __init__(self):
        self.pattern_analyzer = PatternAnalyzer()
        self.network_analyzer = NetworkAnalyzer()
        self.behavior_analyzer = BehaviorAnalyzer()
    
    async def analyze(self, event: UsageEvent) -> FraudSignal:
        """Detect self-dealing patterns"""
        
        risk_indicators = []
        total_score = 0.0
        
        # 1. Direct user-provider match
        if event.user_id == event.provider_id:
            risk_indicators.append("direct_self_dealing")
            total_score += 0.9
        
        # 2. IP address correlation
        user_ips = await self.get_recent_user_ips(event.user_id)
        provider_ips = await self.get_recent_provider_ips(event.provider_id)
        
        ip_overlap = len(set(user_ips) & set(provider_ips))
        if ip_overlap > 0:
            risk_indicators.append("ip_correlation")
            total_score += min(0.7, ip_overlap * 0.2)
        
        # 3. Payment method correlation
        user_payment_methods = await self.get_user_payment_methods(event.user_id)
        provider_payment_methods = await self.get_provider_payment_methods(event.provider_id)
        
        payment_overlap = len(set(user_payment_methods) & set(provider_payment_methods))
        if payment_overlap > 0:
            risk_indicators.append("payment_correlation")
            total_score += min(0.6, payment_overlap * 0.3)
        
        # 4. Temporal pattern analysis
        temporal_correlation = await self.analyze_temporal_patterns(event.user_id, event.provider_id)
        if temporal_correlation > 0.8:
            risk_indicators.append("temporal_correlation")
            total_score += 0.5
        
        # 5. Geographic correlation
        user_location = await self.get_user_location(event.user_id)
        provider_location = await self.get_provider_location(event.provider_id)
        
        if user_location and provider_location:
            distance = calculate_distance(user_location, provider_location)
            if distance < 1:  # Same location
                risk_indicators.append("geographic_correlation")
                total_score += 0.4
        
        # 6. Usage pattern analysis
        usage_similarity = await self.analyze_usage_patterns(event.user_id, event.provider_id)
        if usage_similarity > 0.9:
            risk_indicators.append("usage_pattern_similarity")
            total_score += 0.3
        
        # Cap the total score at 1.0
        final_score = min(1.0, total_score)
        
        return FraudSignal(
            score=final_score,
            confidence=0.9 if len(risk_indicators) >= 3 else 0.7,
            risk_factors=risk_indicators,
            details={
                "user_id": event.user_id,
                "provider_id": event.provider_id,
                "ip_overlap_count": ip_overlap,
                "payment_overlap_count": payment_overlap,
                "temporal_correlation": temporal_correlation,
                "usage_similarity": usage_similarity,
                "geographic_distance_km": distance if 'distance' in locals() else None
            }
        )

class BotDetector:
    """Detect automated/bot usage patterns"""
    
    async def analyze(self, event: UsageEvent) -> FraudSignal:
        """Detect bot-like behavior patterns"""
        
        user_id = event.user_id
        recent_events = await self.get_recent_user_events(user_id, hours=24)
        
        risk_score = 0.0
        risk_factors = []
        
        # 1. Request frequency analysis
        request_intervals = self.calculate_request_intervals(recent_events)
        if self.is_too_regular(request_intervals):
            risk_factors.append("regular_timing")
            risk_score += 0.4
        
        # 2. Request pattern uniformity
        request_patterns = self.analyze_request_patterns(recent_events)
        if request_patterns.uniformity_score > 0.9:
            risk_factors.append("uniform_requests")
            risk_score += 0.3
        
        # 3. Human-like variation analysis
        variation_score = self.calculate_human_variation(recent_events)
        if variation_score < 0.2:
            risk_factors.append("low_variation")
            risk_score += 0.5
        
        # 4. Response time analysis
        if event.latency_ms and event.latency_ms < 100:  # Too fast response
            risk_factors.append("fast_response")
            risk_score += 0.2
        
        # 5. User agent analysis
        user_agent_score = await self.analyze_user_agent(user_id)
        if user_agent_score > 0.7:
            risk_factors.append("bot_user_agent")
            risk_score += 0.3
        
        return FraudSignal(
            score=min(1.0, risk_score),
            confidence=0.8,
            risk_factors=risk_factors,
            details={
                "request_regularity": self.is_too_regular(request_intervals),
                "pattern_uniformity": request_patterns.uniformity_score,
                "human_variation": variation_score,
                "user_agent_score": user_agent_score
            }
        )
```

---

## Blockchain Integration for Usage Tracking

### Smart Contract for Usage Verification
```solidity
// Usage verification and billing smart contract
pragma solidity ^0.8.19;

contract UsageVerificationContract {
    struct UsageRecord {
        bytes32 recordId;
        address user;
        address provider;
        string modelName;
        uint256 tokensProcessed;
        uint256 computeTimeMs;
        uint256 cost;
        uint256 timestamp;
        bytes32 proofHash;
        bool verified;
    }
    
    mapping(bytes32 => UsageRecord) public usageRecords;
    mapping(address => uint256) public userBalances;
    mapping(address => uint256) public providerEarnings;
    
    event UsageRecorded(bytes32 indexed recordId, address indexed user, address indexed provider);
    event UsageVerified(bytes32 indexed recordId, bool verified);
    event PaymentProcessed(bytes32 indexed recordId, uint256 amount);
    
    modifier onlyVerifiedProvider(address provider) {
        require(isVerifiedProvider(provider), "Provider not verified");
        _;
    }
    
    function recordUsage(
        bytes32 recordId,
        address user,
        address provider,
        string calldata modelName,
        uint256 tokensProcessed,
        uint256 computeTimeMs,
        uint256 cost,
        bytes32 proofHash
    ) external onlyVerifiedProvider(provider) {
        require(usageRecords[recordId].recordId == bytes32(0), "Record already exists");
        
        usageRecords[recordId] = UsageRecord({
            recordId: recordId,
            user: user,
            provider: provider,
            modelName: modelName,
            tokensProcessed: tokensProcessed,
            computeTimeMs: computeTimeMs,
            cost: cost,
            timestamp: block.timestamp,
            proofHash: proofHash,
            verified: false
        });
        
        emit UsageRecorded(recordId, user, provider);
    }
    
    function verifyUsage(bytes32 recordId, bytes calldata proof) external {
        UsageRecord storage record = usageRecords[recordId];
        require(record.recordId != bytes32(0), "Record not found");
        require(!record.verified, "Already verified");
        
        // Verify the cryptographic proof
        bool isValid = verifyComputeProof(record, proof);
        require(isValid, "Invalid proof");
        
        record.verified = true;
        
        // Process payment
        processPayment(record);
        
        emit UsageVerified(recordId, true);
    }
    
    function verifyComputeProof(UsageRecord memory record, bytes calldata proof) internal pure returns (bool) {
        // Implement zero-knowledge proof verification
        // This would verify that computation was actually performed
        // without revealing the actual input/output data
        
        bytes32 computedHash = keccak256(abi.encodePacked(
            record.modelName,
            record.tokensProcessed,
            record.computeTimeMs,
            proof
        ));
        
        return computedHash == record.proofHash;
    }
    
    function processPayment(UsageRecord memory record) internal {
        uint256 platformFee = record.cost * 25 / 1000; // 2.5%
        uint256 providerPayment = record.cost - platformFee;
        
        // Update balances
        providerEarnings[record.provider] += providerPayment;
        
        emit PaymentProcessed(record.recordId, record.cost);
    }
}
```

### Blockchain Integration Service
```python
class BlockchainUsageIntegration:
    def __init__(self):
        self.web3 = Web3(Web3.HTTPProvider(os.getenv('ETHEREUM_RPC_URL')))
        self.polygon_web3 = Web3(Web3.HTTPProvider(os.getenv('POLYGON_RPC_URL')))
        self.usage_contract = self.load_contract('UsageVerificationContract')
        self.crypto_payment_processor = CryptoPaymentProcessor()
    
    async def record_usage_on_chain(self, usage_event: UsageEvent) -> str:
        """Record usage event on blockchain for verification"""
        
        # Generate cryptographic proof of computation
        proof = await self.generate_compute_proof(usage_event)
        
        # Create usage record hash
        record_hash = self.create_record_hash(usage_event, proof)
        
        # Submit to blockchain (using Polygon for lower fees)
        tx_hash = await self.submit_usage_record(
            record_id=usage_event.event_id,
            user=usage_event.user_id,
            provider=usage_event.provider_id,
            model_name=usage_event.model_name,
            tokens_processed=usage_event.tokens_processed,
            compute_time_ms=usage_event.compute_time_ms,
            cost=usage_event.estimated_cost_usd,
            proof_hash=record_hash
        )
        
        return tx_hash
    
    async def verify_usage_on_chain(self, event_id: str, proof: bytes) -> bool:
        """Verify usage computation on blockchain"""
        
        try:
            # Submit verification transaction
            tx_hash = await self.usage_contract.functions.verifyUsage(
                event_id.encode(),
                proof
            ).transact({'from': self.web3.eth.default_account})
            
            # Wait for confirmation
            receipt = await self.web3.eth.wait_for_transaction_receipt(tx_hash)
            
            return receipt['status'] == 1
            
        except Exception as e:
            logger.error(f"Blockchain verification failed: {e}")
            return False
    
    async def generate_compute_proof(self, usage_event: UsageEvent) -> bytes:
        """Generate zero-knowledge proof of computation"""
        
        # This would implement a zero-knowledge proof system
        # that proves computation was performed without revealing
        # the actual input/output data
        
        # For now, using a simplified hash-based proof
        proof_data = {
            "model_name": usage_event.model_name,
            "tokens_processed": usage_event.tokens_processed,
            "compute_time_ms": usage_event.compute_time_ms,
            "node_id": usage_event.node_id,
            "timestamp": usage_event.timestamp
        }
        
        # Create cryptographic commitment
        commitment = hashlib.sha256(
            json.dumps(proof_data, sort_keys=True).encode()
        ).digest()
        
        return commitment
    
    async def process_crypto_payment(self, payment_request: CryptoPaymentRequest) -> PaymentResult:
        """Process cryptocurrency payments for API usage"""
        
        supported_tokens = ['ETH', 'MATIC', 'USDC', 'GPTC']
        
        if payment_request.token not in supported_tokens:
            raise UnsupportedTokenError(f"Token {payment_request.token} not supported")
        
        # Convert USD amount to token amount
        token_amount = await self.crypto_payment_processor.convert_usd_to_token(
            usd_amount=payment_request.amount_usd,
            token=payment_request.token
        )
        
        # Process the payment
        result = await self.crypto_payment_processor.process_payment(
            from_address=payment_request.from_address,
            amount=token_amount,
            token=payment_request.token,
            memo=f"GPT-Core API usage - {payment_request.user_id}"
        )
        
        return result
```

---

## Dashboard & Reporting

### Real-Time Analytics Dashboard
```python
class AnalyticsDashboard:
    def __init__(self):
        self.clickhouse_client = ClickHouseClient()
        self.redis_client = RedisClient()
        self.dashboard_cache = DashboardCache()
    
    async def get_dashboard_data(self, user_id: str, time_range: str = "24h") -> DashboardData:
        """Get comprehensive dashboard data for user"""
        
        # Check cache first
        cache_key = f"dashboard:{user_id}:{time_range}"
        cached_data = await self.dashboard_cache.get(cache_key)
        
        if cached_data:
            return cached_data
        
        # Get time range boundaries
        end_time = datetime.utcnow()
        start_time = self.calculate_start_time(end_time, time_range)
        
        # Parallel data retrieval
        data_tasks = [
            self.get_usage_metrics(user_id, start_time, end_time),
            self.get_cost_analytics(user_id, start_time, end_time),
            self.get_performance_metrics(user_id, start_time, end_time),
            self.get_model_usage_breakdown(user_id, start_time, end_time),
            self.get_regional_performance(user_id, start_time, end_time),
            self.get_billing_summary(user_id, start_time, end_time)
        ]
        
        results = await asyncio.gather(*data_tasks)
        
        dashboard_data = DashboardData(
            usage_metrics=results[0],
            cost_analytics=results[1],
            performance_metrics=results[2],
            model_breakdown=results[3],
            regional_performance=results[4],
            billing_summary=results[5],
            generated_at=datetime.utcnow(),
            time_range=time_range
        )
        
        # Cache the result
        await self.dashboard_cache.set(cache_key, dashboard_data, ttl=300)  # 5 minutes
        
        return dashboard_data
    
    async def get_usage_metrics(self, user_id: str, start_time: datetime, end_time: datetime):
        """Get detailed usage metrics"""
        
        query = """
        SELECT
            count(*) as total_requests,
            sum(tokens_processed) as total_tokens,
            avg(latency_ms) as avg_latency,
            sum(case when status_code >= 400 then 1 else 0 end) as error_count,
            countDistinct(model_name) as unique_models_used,
            sum(compute_time_ms) as total_compute_time
        FROM usage_events
        WHERE user_id = %(user_id)s
          AND timestamp BETWEEN %(start_time)s AND %(end_time)s
          AND event_type = 'request_completed'
        """
        
        result = await self.clickhouse_client.execute(query, {
            'user_id': user_id,
            'start_time': start_time.timestamp(),
            'end_time': end_time.timestamp()
        })
        
        return UsageMetrics(**result[0]) if result else UsageMetrics()
    
    async def get_cost_analytics(self, user_id: str, start_time: datetime, end_time: datetime):
        """Get detailed cost analytics"""
        
        query = """
        SELECT
            sum(estimated_cost_usd) as total_cost,
            avg(estimated_cost_usd) as avg_cost_per_request,
            sum(estimated_cost_usd) / sum(tokens_processed) as cost_per_token,
            model_name,
            sum(estimated_cost_usd) as model_cost
        FROM usage_events
        WHERE user_id = %(user_id)s
          AND timestamp BETWEEN %(start_time)s AND %(end_time)s
          AND event_type = 'request_completed'
        GROUP BY model_name
        ORDER BY model_cost DESC
        """
        
        results = await self.clickhouse_client.execute(query, {
            'user_id': user_id,
            'start_time': start_time.timestamp(),
            'end_time': end_time.timestamp()
        })
        
        return CostAnalytics(
            total_cost=sum(r['total_cost'] for r in results),
            avg_cost_per_request=sum(r['avg_cost_per_request'] for r in results) / len(results) if results else 0,
            cost_per_token=sum(r['cost_per_token'] for r in results) / len(results) if results else 0,
            cost_by_model=[
                ModelCost(model=r['model_name'], cost=r['model_cost'])
                for r in results
            ]
        )
```

This comprehensive API Gateway and Usage Tracking architecture provides the foundation for scaling GPT-Core.cloud from its current 3-node setup to a global, blockchain-integrated platform capable of handling millions of requests while maintaining transparency, fairness, and optimal performance.

<function_calls>
<invoke name="TodoWrite">
<parameter name="todos">[{"content": "Create Phase 1 implementation guide (current 3-node setup expansion)", "status": "completed"}, {"content": "Create Phase 2 multi-regional architecture document", "status": "completed"}, {"content": "Create Phase 3 blockchain integration and scaling plan", "status": "completed"}, {"content": "Create early user onboarding strategy document", "status": "completed"}, {"content": "Create technical implementation roadmap with blockchain considerations", "status": "completed"}, {"content": "Create API gateway and usage tracking architecture", "status": "completed"}]