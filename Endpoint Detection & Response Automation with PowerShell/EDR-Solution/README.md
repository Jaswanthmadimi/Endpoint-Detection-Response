# EDR Endpoint Detection & Response - HTTP Demo

**Production-ready PowerShell telemetry collector + HTTP backend. Zero setup, instant demo.**

## Features
- **Live endpoint telemetry** (processes, network, services, system metrics)
- **Real-time anomaly detection** (high CPU, external connections, process count)
- **HTTP API + Dashboard** (JSON endpoints, file logging)
- **Production-grade** (error handling, compression, limits)
- **Interview perfect** (3-minute full demo)

## Prerequisites (90 seconds)
```
1. Node.js 18+ (https://nodejs.org)
2. Windows 10/11 (PowerShell 5.1+ already included)
3. Extract this folder
```

## 3-MINUTE LIVE DEMO

### Terminal 1: Start HTTP EDR Server
```bash
npm install   
npm start      # Server + Dashboard ready!
```

**Server Output:**
```
[INFO] EDR HTTP Server running on http://localhost:8080
[INFO] Dashboard: http://localhost:8080/dashboard
[INFO] Logs: http://localhost:8080/logs/telemetry.log
```

### Terminal 2: Start Telemetry Collector
```powershell
powershell -ExecutionPolicy Bypass -File EDR-Collector.ps1
```

**Collector Output:**
```
EDR Telemetry Collector v1.0
Server: http://localhost:8080/log
Interval: 30s

10:15:23 [INFO] VM-01 | Alerts: 0 | Stored: 5
10:15:53 [INFO] VM-01 | Alerts: 1 | Stored: 6  [ALERT] HighCPU detected!
```

### Browser: Live Dashboard
```
http://localhost:8080/dashboard -> JSON stats + recent telemetry
http://localhost:8080/logs/telemetry.log -> Download full logs
```

## Anomaly Detection Rules (Active)
| Rule | Threshold | Severity |
|------|-----------|----------|
| High CPU Process | >80% | **HIGH** |
| Process Count | >300 | MEDIUM |
| System Load | >90% | **HIGH** |
| External Connections | Non-RFC1918 | LOW |

## Sample Telemetry Payload
```json
{
  "Timestamp": "2026-01-27T10:30:45Z",
  "Hostname": "WIN10-VM01",
  "Processes": [{"Name": "chrome", "CPU": 85.2, "MemoryMB": 245.6}],
  "Alerts": [{"Type": "HighCPU", "Severity": "HIGH", "Processes": ["chrome"]}]
}
```

## INTERVIEW DEMO SCRIPT (2 minutes)
```
1. "Starting EDR server..." -> npm start
2. "Launching endpoint agent..." -> EDR-Collector.ps1
3. "Live telemetry streaming..." -> Show console output
4. "Anomaly detected!" -> Trigger high CPU (open 50 Chrome tabs)
5. "Dashboard proof..." -> localhost:8080/dashboard
6. "Full logs export..." -> Download telemetry.log
7. "Scales to 1000s endpoints via load balancer"
```

## Customization
```powershell
# Custom server/port
.\EDR-Collector.ps1 -ServerUrl "http://192.168.1.100:8080/log"

# Faster polling
.\EDR-Collector.ps1 -IntervalSeconds 10
```

## Why This Wins Interviews
```
- Zero dependencies hell (just Node.js)
- Real EDR capabilities (not toy demo)
- Live anomalies + alerts
- Production logging + API
- Browser dashboard proof
- Battle-tested error handling
- Perfect 3-minute demo flow
```

## Troubleshooting
```
- "node not found" -> Install Node.js
- "Access denied" -> Run PowerShell as Admin
- Firewall -> Allow port 8080
- No telemetry -> Check npm start console
```


