# Redis Helm Chart (Master-Replica)

This chart deploys Redis in a master-replica topology using the official Redis Docker image from Docker Hub.

- Master StatefulSet: 1 pod (write endpoint)
- Replica StatefulSet: configurable count (read endpoint)
- Authentication: optional, enabled by default
- Persistence: enabled for master and replicas
- Monitoring: redis_exporter sidecar + ServiceMonitor for Prometheus Operator

## References

- Redis Docker install docs:
  https://redis.io/docs/latest/operate/oss_and_stack/install/install-stack/docker/
- Official Redis Docker image:
  https://hub.docker.com/_/redis

The Redis docs use the pattern `redis:<version>` when running on Docker. This chart follows the same model and defaults to:

- image.repository: redis
- image.tag: 8.6-alpine
- Full image path: `docker.io/library/redis:8.6-alpine`

## Prerequisites

- Kubernetes 1.24+
- Helm 3.10+
- Prometheus Operator CRDs for automatic ServiceMonitor discovery:
  - monitoring.coreos.com/v1 ServiceMonitor

## Install

```bash
helm install redis ./ -n data --create-namespace -f values.yaml
```

## Upgrade

```bash
helm upgrade redis ./ -n data -f values.yaml
```

## Uninstall

```bash
helm uninstall redis -n data
```

## Endpoints

After install, services are created:

- Master (writes): <release>-redis-master:6379
- Replicas (reads): <release>-redis-slave:6379
- Master metrics: <release>-redis-master-metrics:9121
- Replica metrics: <release>-redis-slave-metrics:9121

## Monitoring and Scraping

This chart supports monitoring when `metrics.enabled=true` (disabled by default):

- Adds a redis_exporter sidecar to master and replica pods
  - Image repository: oliver006/redis_exporter
  - Image tag: v1.66.0
  - Full image path: `docker.io/oliver006/redis_exporter:v1.66.0`
- Exposes /metrics on port 9121
- Creates Service resources for metrics
- Creates a ServiceMonitor when metrics.serviceMonitor.enabled=true

If your Prometheus instance does not pick up the ServiceMonitor, set labels that match your Prometheus Operator serviceMonitorSelector.

Example:

```yaml
metrics:
  serviceMonitor:
    enabled: true
    additionalLabels:
      release: kube-prometheus-stack
```

## Health Checks

Redis pods include Kubernetes probes:

- `startupProbe` to tolerate slower startup/replay before liveness kicks in
- `readinessProbe` so traffic only goes to ready pods
- `livenessProbe` so stuck pods are restarted

Probe timings are configurable in values:

```yaml
master:
  probes:
    startup:
      periodSeconds: 5
      failureThreshold: 60
    readiness:
      initialDelaySeconds: 10
      periodSeconds: 5
      failureThreshold: 5
    liveness:
      initialDelaySeconds: 20
      periodSeconds: 5
      failureThreshold: 5

slaves:
  probes:
    startup:
      periodSeconds: 5
      failureThreshold: 60
    readiness:
      initialDelaySeconds: 10
      periodSeconds: 5
      failureThreshold: 5
    liveness:
      initialDelaySeconds: 20
      periodSeconds: 5
      failureThreshold: 5
```

## Core Values

These are the most important values to tune.

| Key | Default | Purpose |
|---|---|---|
| image.repository | redis | Official Redis image repository |
| image.tag | 8.6-alpine | Redis image tag |
| slave.replicaCount | 1 | Number of replica pods |
| auth.enabled | true | Enable Redis AUTH |
| auth.password | "" | Static password; when empty, chart generates one |
| auth.existingSecret | "" | Use an existing Secret instead of chart-generated Secret |
| master.persistence.enabled | true | Enable persistent volume for master |
| master.persistence.size | 10Gi | Master PVC size |
| slaves.persistence.enabled | true | Enable persistent volume for replicas |
| slaves.persistence.size | 10Gi | Replica PVC size |
| master.service.type | ClusterIP | Service type for write endpoint |
| slaves.service.type | ClusterIP | Service type for read endpoint |
| master.probes.startup.periodSeconds | 5 | Startup probe interval for master |
| master.probes.startup.failureThreshold | 60 | Startup probe failures before master restart |
| master.probes.readiness.initialDelaySeconds | 10 | Readiness initial delay for master |
| master.probes.liveness.initialDelaySeconds | 20 | Liveness initial delay for master |
| slaves.probes.startup.periodSeconds | 5 | Startup probe interval for replicas |
| slaves.probes.startup.failureThreshold | 60 | Startup probe failures before replica restart |
| slaves.probes.readiness.initialDelaySeconds | 10 | Readiness initial delay for replicas |
| slaves.probes.liveness.initialDelaySeconds | 20 | Liveness initial delay for replicas |
| metrics.enabled | false | Enable redis_exporter sidecar |
| metrics.image.repository | oliver006/redis_exporter | Metrics exporter image repository |
| metrics.image.tag | v1.66.0 | Metrics exporter image tag |
| metrics.serviceMonitor.enabled | true | Create ServiceMonitor resource |
| metrics.serviceMonitor.additionalLabels | {} | Labels to match Prometheus selector |

## Example Production Overrides

```yaml
image:
  repository: redis
  tag: 8.6.2-alpine

slave:
  replicaCount: 3

auth:
  enabled: true
  existingSecret: redis-auth
  existingSecretPasswordKey: redis-password

master:
  persistence:
    size: 50Gi
  resources:
    requests:
      cpu: 500m
      memory: 1Gi
    limits:
      cpu: "2"
      memory: 2Gi

slaves:
  persistence:
    size: 50Gi
  resources:
    requests:
      cpu: 250m
      memory: 512Mi
    limits:
      cpu: "1"
      memory: 1Gi

metrics:
  enabled: true
  serviceMonitor:
    enabled: true
    additionalLabels:
      release: kube-prometheus-stack
    interval: 30s
```

Install with custom values:

```bash
helm install redis ./ -n data --create-namespace -f values-prod.yaml
```
