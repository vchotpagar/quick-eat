const express = require('express');
const client = require('prom-client');
const { chaosFlags, triggerMemoryLeak, resetChaos } = require('./chaos/flags');

const app = express();
app.use(express.json());

// Prometheus Default Metrics (CPU, Memory, Event Loop)
const register = new client.Registry();
client.collectDefaultMetrics({ register });

// Custom Metric: HTTP Request Duration & Count
const httpRequestCounter = new client.Counter({
  name: 'quickeat_http_requests_total',
  help: 'Total HTTP requests',
  labelNames: ['method', 'route', 'status'],
  registers: [register]
});

// Structured JSON Logger (CloudWatch / Loki मध्ये शोधायला सोपे)
function log(level, event, details = {}) {
  console.log(JSON.stringify({
    timestamp: new Date().toISOString(),
    level,
    app: 'quick-eat-backend',
    event,
    ...details
  }));
}

// Demo Data
const menu = [
  { id: 1, name: 'Veg Thali Special', price: 180, restaurant: 'Nagpur Spice' },
  { id: 2, name: 'Paneer Biryani', price: 240, restaurant: 'Pune Tadka' },
  { id: 3, name: 'Masala Dosa', price: 90, restaurant: 'Udupi Express' }
];
const orders = [];

// 1. Health Checks (Kubernetes Liveness & Readiness Probes)
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'UP', service: 'quick-eat-backend' });
});

app.get('/ready', (req, res) => {
  if (chaosFlags.unhealthy) {
    log('ERROR', 'readiness_check_failed', { reason: 'chaos_unhealthy_enabled' });
    httpRequestCounter.inc({ method: 'GET', route: '/ready', status: 503 });
    return res.status(503).json({ status: 'NOT_READY', reason: 'Simulated failure' });
  }
  res.status(200).json({ status: 'READY' });
});

// 2. Prometheus Metrics Endpoint
app.get('/metrics', async (req, res) => {
  res.set('Content-Type', register.contentType);
  res.end(await register.metrics());
});

// 3. Menu API (Slow DB Query Simulation)
app.get('/api/menu', async (req, res) => {
  if (chaosFlags.memoryLeak) {
    const mb = triggerMemoryLeak();
    log('WARN', 'memory_leak_triggered', { leaked_mb: mb });
  }

  if (chaosFlags.dbSlow) {
    log('WARN', 'db_query_slow', { endpoint: '/api/menu', delay_ms: 4000 });
    await new Promise(resolve => setTimeout(resolve, 4000));
  }

  httpRequestCounter.inc({ method: 'GET', route: '/api/menu', status: 200 });
  log('INFO', 'menu_fetched', { count: menu.length });
  res.json({ items: menu });
});

// 4. Create Order & Payment Gateway Simulation
app.post('/api/orders', async (req, res) => {
  const { customer, itemId, amount } = req.body;
  const orderId = `QE-${Date.now()}`;

  // बग १: Payment Gateway Timeout (504)
  if (chaosFlags.paymentTimeout) {
    log('ERROR', 'payment_gateway_timeout', { orderId, customer, error: '504 Gateway Timeout' });
    httpRequestCounter.inc({ method: 'POST', route: '/api/orders', status: 504 });
    return res.status(504).json({
      error: 'Payment Gateway Timeout',
      orderId,
      message: 'Please try again later.'
    });
  }

  // बग २: पैसे कट झाले, पण Webhook फेल झाल्यामुळे ऑर्डर PENDING राहिली
  if (chaosFlags.webhookFail) {
    const order = { orderId, customer, itemId, amount, status: 'PENDING_PAYMENT_WEBHOOK' };
    orders.push(order);
    log('ERROR', 'payment_webhook_failed', { orderId, customer, amount, status: order.status });
    httpRequestCounter.inc({ method: 'POST', route: '/api/orders', status: 202 });
    return res.status(202).json({
      message: 'Payment deducted, waiting for webhook confirmation.',
      order
    });
  }

  // Normal Successful Order
  const order = { orderId, customer, itemId, amount, status: 'CONFIRMED' };
  orders.push(order);
  log('INFO', 'order_confirmed', { orderId, customer, amount });
  httpRequestCounter.inc({ method: 'POST', route: '/api/orders', status: 201 });
  res.status(201).json({ message: 'Order confirmed!', order });
});

app.get('/api/orders', (req, res) => {
  res.json({ orders });
});

// 5. Chaos Control Endpoints (बग्स चालू/बंद करण्यासाठी)
app.post('/chaos/enable/:bug', (req, res) => {
  const bug = req.params.bug;
  if (!(bug in chaosFlags)) {
    return res.status(400).json({ error: 'Unknown bug', available: Object.keys(chaosFlags) });
  }
  chaosFlags[bug] = true;
  log('WARN', 'chaos_bug_enabled', { bug });
  res.json({ message: `Chaos bug '${bug}' ENABLED`, chaosFlags });
});

app.post('/chaos/reset', (req, res) => {
  resetChaos();
  log('INFO', 'chaos_reset', {});
  res.json({ message: 'All chaos bugs RESET', chaosFlags });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  log('INFO', 'server_started', { port: PORT });
});