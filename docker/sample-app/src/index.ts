import express from "express";
import { collectDefaultMetrics, register } from "prom-client";

const app = express();
const PORT = parseInt(process.env.PORT || "3000", 10);
const START_TIME = new Date().toISOString();

// Prometheus default metrics
collectDefaultMetrics({ prefix: "sample_app_" });

// Health check — used by K8s liveness probe
app.get("/health", (_req, res) => {
  res.json({
    status: "ok",
    timestamp: new Date().toISOString(),
  });
});

// Readiness check — used by K8s readiness probe
app.get("/ready", (_req, res) => {
  res.json({
    status: "ready",
    timestamp: new Date().toISOString(),
  });
});

// Application info
app.get("/info", (_req, res) => {
  res.json({
    name: "sample-app",
    version: process.env.APP_VERSION || "1.0.0",
    environment: process.env.NODE_ENV || "development",
    region: process.env.AWS_REGION || "unknown",
    startedAt: START_TIME,
    uptime: process.uptime(),
    node: process.version,
  });
});

// Root endpoint
app.get("/", (_req, res) => {
  res.json({
    message: "cloud-infra-iac sample application",
    endpoints: {
      health: "/health",
      ready: "/ready",
      info: "/info",
      metrics: "/metrics",
    },
  });
});

// Prometheus metrics endpoint
app.get("/metrics", async (_req, res) => {
  res.set("Content-Type", register.contentType);
  res.end(await register.metrics());
});

app.listen(PORT, "0.0.0.0", () => {
  console.log(`Server running on port ${PORT}`);
});
