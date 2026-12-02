# Proposal

Jira: CPCAP-17098 "Add monitoring of Envoy Gateway" (Story, Critical, fix version 27.1). Related: PSUPCLCAP-4814, JCPR-3112.

## Why

Projects are migrating from Ingress-NGINX to Cloud Platform Envoy Gateway. The Envoy proxies and the Envoy Gateway controller already expose Prometheus metrics, but the platform monitoring stack does not scrape them, and there are no dashboards or alerts. Operators lose the request rate, latency, bytes and HTTP status visibility that Ingress-NGINX monitoring gave them.

## What Changes

- Add a new, third Helm chart `charts/envoy-gateway-monitoring/`. It delivers scrape configs, Grafana dashboards and alert rules for Envoy Gateway as monitoring-operator custom resources:
  - `PodMonitor` (`monitoring.coreos.com/v1`) for the Envoy proxies of every Gateway on our GatewayClasses (`default-internal-gateway`, `default-external-gateway` and any additional Gateway).
  - `PodMonitor` for the Envoy Gateway controller.
  - Three `GrafanaDashboard` (`integreatly.org/v1alpha1`) resources: "Envoy Gateway / Proxy", "Envoy Gateway / Routes and Upstreams" and "Envoy Gateway / Controller". The dashboards are copied once from upstream envoyproxy/gateway v1.9.3 `gateway-addons-helm` and owned by us from then on.
  - `PrometheusRule` (`monitoring.coreos.com/v1`) with per-route 4xx, 5xx and latency alerts modelled on the Ingress-NGINX alerts, plus control-plane alerts.
- The chart is separate because Envoy Gateway is usually installed before monitoring-operator, so this chart can be installed later. It has no CRD-detection guard: if the monitoring CRDs are missing, the install fails loudly.
- Scraping is limited to the Envoy Gateway namespace (`targetNamespace`, which defaults to the release namespace). Istio and other Envoys on the cluster are never scraped.
- Register the chart in `.qubership/helm-charts-release-config.yaml` as `qubership-envoy-gateway-monitoring`. It is released with the same version as `envoy-gateway` and `envoy-gateway-cr`. The transfer image already copies all of `charts/`.
- Update `CLAUDE.md`, `README.md` and `docs/public/` for three charts: install order, prerequisites (monitoring-operator CRDs), values table, alert caveats and the `helm template` test steps.
- The existing charts `envoy-gateway` and `envoy-gateway-cr` are not changed functionally. Nothing is **BREAKING**.

Out of scope:
- The upstream `gateway-addons-helm` subcharts and any Prometheus, Grafana, Loki, Tempo, Fluent Bit or other addon component.
- The global rate-limit and resources-monitor dashboards.
- Changes to what Envoy emits (`EnvoyProxy.spec.telemetry`). If ever needed, they belong in `envoy-gateway-cr`.

## Capabilities

### New Capabilities

- `monitoring-chart`: Packaging, installation and release contract of the `envoy-gateway-monitoring` chart. Covers the CR API versions, common labels, the CRD prerequisite and loud failure, values validation, version alignment and the documented compatibility contract.
- `metrics-scraping`: Which Envoy Gateway pods are scraped, how they are scraped, and which target labels (`gateway`, `node`) are attached. Covers the proxy and controller PodMonitors and Istio isolation.
- `monitoring-dashboards`: The three Grafana dashboards: titles, uids, tags, variables, and the required label matchers on every query.
- `monitoring-alerts`: Prometheus alert rules for the data plane (per-route error rate and latency) and the control plane, with configurable thresholds and documented caveats.

### Modified Capabilities

None. `openspec/specs/` has no existing capabilities.

## Impact

- New: `charts/envoy-gateway-monitoring/` (`Chart.yaml`, `values.yaml`, `values.schema.json`, `dashboards/*.json`, `templates/*.yaml`).
- Modified: `.qubership/helm-charts-release-config.yaml`, `CLAUDE.md`, `README.md`, `docs/public/Installation.md` (and possibly a new monitoring doc under `docs/public/`).
- Runtime dependencies: the monitoring-operator CRDs (`PodMonitor`, `PrometheusRule`, `GrafanaDashboard`) must exist in the cluster before install.
- Upstream contract relied on: proxy pod labels set by Envoy Gateway (`app.kubernetes.io/name: envoy`, `app.kubernetes.io/component: proxy`, `app.kubernetes.io/managed-by: envoy-gateway`, `gateway.envoyproxy.io/owning-gateway-name`), the controller label `control-plane: envoy-gateway`, metrics port `metrics` (19001), and the paths `/stats/prometheus` (proxy) and `/metrics` (controller).
- No change to the deployed Envoy Gateway workloads or to the existing charts' values.
