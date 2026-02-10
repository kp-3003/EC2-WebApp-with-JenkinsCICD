const express = require('express');

const app = express();

app.use(express.json());

const startTime = new Date().toISOString();

// Root endpoint
app.get('/', (req, res) => {
  res.json({
    message: 'Welcome to Project 1 - EC2 Jenkins CI/CD Demo',
    endpoints: ['/health', '/api/info', '/api/status']
  });
});

// Health check endpoint
app.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Build/deployment info endpoint
app.get('/api/info', (req, res) => {
  res.json({
    app: 'project1-ec2-jenkins',
    version: process.env.APP_VERSION || '1.0.0',
    buildNumber: process.env.BUILD_NUMBER || 'local',
    gitCommit: process.env.GIT_COMMIT || 'unknown',
    nodeVersion: process.version,
    environment: process.env.NODE_ENV || 'development'
  });
});

// System status endpoint
app.get('/api/status', (req, res) => {
  const uptime = process.uptime();
  res.json({
    status: 'running',
    uptime: `${Math.floor(uptime)}s`,
    startTime,
    memoryUsage: {
      rss: `${Math.round(process.memoryUsage().rss / 1024 / 1024)}MB`,
      heapUsed: `${Math.round(process.memoryUsage().heapUsed / 1024 / 1024)}MB`
    },
    pid: process.pid
  });
});

module.exports = app;
