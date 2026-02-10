const request = require('supertest');
const app = require('../src/index');

describe('Express API', () => {
  describe('GET /', () => {
    it('should return welcome message and endpoint list', async () => {
      const res = await request(app).get('/');
      expect(res.statusCode).toBe(200);
      expect(res.body.message).toContain('Project 1');
      expect(res.body.endpoints).toEqual(
        expect.arrayContaining(['/health', '/api/info', '/api/status'])
      );
    });
  });

  describe('GET /health', () => {
    it('should return status ok', async () => {
      const res = await request(app).get('/health');
      expect(res.statusCode).toBe(200);
      expect(res.body.status).toBe('ok');
    });

    it('should include a timestamp', async () => {
      const res = await request(app).get('/health');
      expect(res.body.timestamp).toBeDefined();
      expect(new Date(res.body.timestamp).toString()).not.toBe('Invalid Date');
    });
  });

  describe('GET /api/info', () => {
    it('should return app info', async () => {
      const res = await request(app).get('/api/info');
      expect(res.statusCode).toBe(200);
      expect(res.body.app).toBe('project1-ec2-jenkins');
      expect(res.body.version).toBeDefined();
      expect(res.body.nodeVersion).toMatch(/^v\d+/);
    });

    it('should include build metadata fields', async () => {
      const res = await request(app).get('/api/info');
      expect(res.body).toHaveProperty('buildNumber');
      expect(res.body).toHaveProperty('gitCommit');
      expect(res.body).toHaveProperty('environment');
    });
  });

  describe('GET /api/status', () => {
    it('should return running status with uptime', async () => {
      const res = await request(app).get('/api/status');
      expect(res.statusCode).toBe(200);
      expect(res.body.status).toBe('running');
      expect(res.body.uptime).toMatch(/^\d+s$/);
    });

    it('should include memory usage info', async () => {
      const res = await request(app).get('/api/status');
      expect(res.body.memoryUsage).toBeDefined();
      expect(res.body.memoryUsage.rss).toMatch(/^\d+MB$/);
      expect(res.body.memoryUsage.heapUsed).toMatch(/^\d+MB$/);
    });

    it('should include startTime and pid', async () => {
      const res = await request(app).get('/api/status');
      expect(res.body.startTime).toBeDefined();
      expect(res.body.pid).toBeGreaterThan(0);
    });
  });

  describe('404 handling', () => {
    it('should return 404 for unknown routes', async () => {
      const res = await request(app).get('/nonexistent');
      expect(res.statusCode).toBe(404);
    });
  });
});
