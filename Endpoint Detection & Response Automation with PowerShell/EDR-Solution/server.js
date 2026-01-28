const express = require('express');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const app = express();

app.use(express.json({ limit: '10mb' }));
app.use(express.static('logs'));

// Store all telemetry
// Note: For assignment scope, we use in-memory storage for fast access 
// and file-based logs for persistence. in production, this should be 
// replaced by Elasticsearch or a similar time-series database.
let telemetryStore = [];
let alertsStore = [];

function getHash(obj) {
    return crypto
        .createHash('sha256')
        .update(JSON.stringify(obj))
        .digest('hex');
}

// HTTP POST endpoint
app.post('/log', (req, res) => {
    const telemetry = req.body;
    const timestamp = new Date().toISOString();

    const telemetryHash = getHash(telemetry);

    if (telemetryStore.some(t => t.hash === telemetryHash)) {
        return res.status(200).json({
            status: 'ignored',
            reason: 'duplicate telemetry'
        });
    }

    // Store in memory
    telemetryStore.push({
        ...telemetry,
        hash: telemetryHash, // Store hash to check future duplicates 
        receivedAt: timestamp
    });
    if (telemetry.Alerts && telemetry.Alerts.length > 0) {
        alertsStore.push({ ...telemetry, receivedAt: timestamp });
    }

    // Write to file
    const logEntry = JSON.stringify({ timestamp, data: telemetry }, null, 2) + '\n';
    fs.appendFileSync('logs/telemetry.log', logEntry);

    console.log(`[INFO] [${timestamp}] ${telemetry.Hostname || 'Unknown'} - ${telemetry.TelemetryType || 'telemetry'} - Alerts: ${telemetry.Alerts?.length || 0}`);

    res.json({
        status: 'success',
        receivedAt: timestamp,
        totalStored: telemetryStore.length,
        alerts: alertsStore.length
    });
});

// Root endpoint - Redirect to dashboard
app.get('/', (req, res) => {
    res.redirect('/dashboard');
});

// Helper for GET /log (Browser visit)
app.get('/log', (req, res) => {
    res.json({ status: 'info', message: 'Send POST requests to this endpoint to store telemetry.' });
});

// Dashboard endpoint
app.get('/dashboard', (req, res) => {
    res.json({
        totalTelemetry: telemetryStore.length,
        totalAlerts: alertsStore.length,
        recent: telemetryStore.slice(-5),
        alerts: alertsStore.slice(-10)
    });
});

// Download logs
app.get('/logs/telemetry.log', (req, res) => {
    const logPath = path.join(__dirname, 'logs', 'telemetry.log');
    if (fs.existsSync(logPath)) {
        res.download(logPath);
    } else {
        res.status(404).send('No logs collected yet. Run the collector script first!');
    }
});

app.listen(8080, () => {
    // Create logs directory
    if (!fs.existsSync('logs')) fs.mkdirSync('logs');
    console.log('[INFO] EDR HTTP Server running on http://localhost:8080');
    console.log('[INFO] Dashboard: http://localhost:8080/dashboard');
    console.log('[INFO] Logs: http://localhost:8080/logs/telemetry.log');
});
