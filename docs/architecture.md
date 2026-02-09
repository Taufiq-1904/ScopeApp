# Network Monitoring Architecture

## High-level flow

1. **Data collection**
   - Device metrics pulled via SNMP (polling) or Agent-based push.
   - Optional REST gateway normalizes payloads.

2. **Ingestion & storage**
   - Time-series data stored in a TSDB (TimescaleDB/InfluxDB).
   - Metadata stored in relational tables (devices, sites, users).

3. **Alert processing**
   - Threshold rules evaluated per metric window.
   - Anomaly detection based on rolling 7-day baseline.

4. **API delivery**
   - REST/GraphQL API serves dashboard, time-series, alerts, and reports.
   - WebSocket/Server-Sent Events for realtime alerts.

## Backend components

- **Collector**: SNMP/Agent/REST collector service.
- **Processor**: streaming rule engine for alerts and anomalies.
- **API**: auth, queries, reporting endpoints.
- **Scheduler**: report generation, retention, housekeeping jobs.

## Suggested data model (relational)

### devices
- id (PK)
- name
- ip_address
- type (server/router/switch)
- status (up/down)
- site_id
- created_at

### device_metrics (time-series)
- device_id (FK)
- ts (timestamp)
- cpu_usage
- memory_usage
- disk_usage
- network_rx_mbps
- network_tx_mbps
- latency_ms
- packet_loss_percent

### alerts
- id (PK)
- device_id (FK)
- metric
- severity (warning/critical)
- status (ongoing/resolved)
- message
- triggered_at
- resolved_at

### anomalies
- id (PK)
- device_id (FK)
- metric
- value
- baseline
- triggered_at

### users
- id (PK)
- username
- password_hash
- role (admin/viewer)
- last_login_at

## Threshold rules (example)

- CPU > 85% → Warning
- Memory > 90% → Warning
- Disk > 90% → Critical
- Ping timeout → Device Down (Critical)

## Anomaly detection

If bandwidth > 1.4 × 7-day average → Anomaly (Warning).

## Example API contract (REST)

- `POST /auth/login` → JWT
- `GET /devices`
- `GET /devices/{id}/metrics?from=&to=&interval=`
- `GET /alerts?status=ongoing`
- `GET /anomalies`
- `POST /reports/export` (CSV/PDF)
