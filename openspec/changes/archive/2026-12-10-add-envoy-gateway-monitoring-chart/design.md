# Design

## Context

See `proposal.md` (Why). Observed state of the repo and upstream that shapes the approach:

- Two charts exist: `envoy-gateway` wraps upstream `gateway-helm` v1.9.0, and `envoy-gateway-cr` holds GatewayClasses, Gateways and EnvoyProxy. Neither renders any monitoring resource.
- Controller: the upstream Deployment template hardcodes `control-plane: envoy-gateway` on the pod. Container ports come from `deployment.ports`, which includes `name: metrics, port: 19001`. Upstream serves controller metrics on `/metrics`.
- Proxies: `envoy-gateway-cr` does not set `EnvoyProxy.spec.telemetry` and does not use `mergeGateways`. Each proxy pod therefore exposes Prometheus stats on the default `metrics` port (19001, `/stats/prometheus`) and carries `gateway.envoyproxy.io/owning-gateway-name`.
- Common label values (`SERVICE_NAME`, `MANAGED_BY: saasDeployer`, `APPLICATION_NAME: envoy-api-gateway`) are top-level values in the existing charts.
- Upstream v1.9.3 dashboards (inspected):
  - `envoy-proxy-global.json`: 30 queries. Variable `Namespace` (multi, All). Several queries have no namespace filter, for example `sum(envoy_server_live)` and the `upstream_rq_xx` panels.
  - `envoy-clusters.json`: 28 queries. Its own variables `cluster` (= `envoy_cluster_name`), `namespace` (route namespace, parsed from `envoy_cluster_name`), `resource` and `rule`. None filters by Kubernetes namespace. It uses `kube_pod_container_resource_limits{container="envoy"}`, a kube-state-metrics series that has no `gateway` label.
  - `envoy-gateway-global.json`: 38 queries, all filtered by `namespace="$Namespace"`. It uses `watchable_*`, `xds_snapshot_create_total`, `xds_snapshot_update_total` (by `status`), `status_update_total`, `resource_apply_total` and `wasm_*`.
- Lint: `.yamlignore` excludes each chart's `templates/**` from yamllint. `.github/linters/.yaml-lint.yml` is the config. The repo-wide yamllint run already reports errors in existing files, so the "yamllint passes" check applies to the files this change adds.
- The transfer image copies `charts/` as a whole. The release action packages every entry in `.qubership/helm-charts-release-config.yaml`.

## Goals / Non-Goals

**Goals:**
- Templates are small and declarative. All tunables live in `values.yaml` and are validated by `values.schema.json`.
- Dashboard JSON stays plain JSON files that can be reviewed, diffed and edited in the Grafana UI and exported back. No Helm templating inside them.
- The query matcher rules are enforced by a repeatable verification script, not only by review.

**Non-Goals:**
- No regular upstream dashboard sync tooling. The rewrite script runs once, and later edits are manual.
- No recording rules, no SLO rules, and no proxy-down or certificate-expiry alerts in this change. The dashboards already show certificate expiry.
- No `ServiceMonitor` or Service objects. Pod-level scraping is enough and matches the old Ingress-NGINX approach.

## Decisions

### D1. Chart layout and values

```
charts/envoy-gateway-monitoring/
  Chart.yaml                 # name envoy-gateway-monitoring, version 0.0.0-latest, appVersion latest
  .helmignore
  values.yaml, values.schema.json
  dashboards/proxy.json, upstreams.json, controller.json
  templates/_helpers.tpl     # egm.labels, egm.targetNamespace, egm.dashboardUid
  templates/podmonitor-proxy.yaml
  templates/podmonitor-controller.yaml
  templates/grafanadashboards.yaml
  templates/prometheusrule.yaml
  templates/NOTES.txt
```

The values shape keeps the existing top-level label keys and groups the rest by resource:

```yaml
SERVICE_NAME: envoy-gateway
MANAGED_BY: saasDeployer
APPLICATION_NAME: envoy-api-gateway
targetNamespace: ""            # "" -> .Release.Namespace
podMonitor:
  proxy:      { enabled: true, interval: 30s, scrapeTimeout: 10s, metricRelabelings: [] }
  controller: { enabled: true, interval: 30s, scrapeTimeout: 10s }
  labels: {}                   # extra labels, for Prometheus podMonitorSelector
grafanaDashboards:
  enabled: true
  labels: {}                   # extra labels, for Grafana dashboardLabelSelector
prometheusRule:
  enabled: true
  labels: {}                   # extra labels, for Prometheus ruleSelector
  alerts:
    http4xx:        { enabled: true, threshold: 5,    for: 1m, severity: high }     # percent
    http5xx:        { enabled: true, threshold: 5,    for: 1m, severity: high }     # percent
    latency:        { enabled: true, threshold: 3000, for: 2m, severity: warning }  # ms, p99
    controllerDown: { enabled: true, for: 5m, severity: high }
    xdsFailures:    { enabled: true, for: 5m, severity: warning }
```

The per-component `enabled` flags and extra-label maps are an assumption, not in the brief. They cost nothing, and they let a site that already owns dashboards, or a Prometheus with a non-default selector, use the chart. All objects are created in the release namespace. `targetNamespace` only drives `namespaceSelector` and the alert matchers.

Alternative considered: hard-coding everything and exposing only thresholds. Rejected, because selector labels differ between monitoring-operator setups.

### D2. Proxy PodMonitor

The selector uses the three upstream proxy labels from the spec, with `namespaceSelector.matchNames: [ <targetNamespace> ]`. The endpoint is `port: metrics`, `path: /stats/prometheus`, 30s/10s. Relabelings:

```yaml
- sourceLabels: [ __meta_kubernetes_pod_label_gateway_envoyproxy_io_owning_gateway_name ]
  targetLabel: gateway
- sourceLabels: [ __meta_kubernetes_pod_node_name ]
  targetLabel: node
```

`metricRelabelings` is rendered from values only when the list is not empty.

Relabeling was chosen over `podTargetLabels`, which would produce `gateway_envoyproxy_io_owning_gateway_name`. The standard `namespace`, `pod` and `container` target labels are kept. The dashboards rely on `pod` for the kube-state-metrics join (D5).

### D3. Controller PodMonitor and stable job label

The selector is `control-plane: envoy-gateway` in `targetNamespace`, with `port: metrics` and `path: /metrics`. A relabeling sets `job` to the fixed value `envoy-gateway-controller`. The `up`-based alert (D6) then does not depend on the `<namespace>/<podmonitor-name>` job naming, which differs between Prometheus Operator and VictoriaMetrics vmagent conversion.

### D4. Dashboard delivery and uid

Each `dashboards/*.json` carries the final title and tags (`k8s`, `envoy-gateway`). It has the literal placeholder `"uid": "__DASHBOARD_UID__"`. The template does:

```
{{- $uid := printf "egw-%s-%s" "proxy" (sha256sum .Release.Namespace | trunc 16) }}
json: {{ .Files.Get "dashboards/proxy.json" | replace "__DASHBOARD_UID__" $uid | toJson }}   # or a block scalar
```

The short bases are `proxy`, `upstreams` and `controller`. The distinct base keeps the three uids of one install apart, and the namespace hash keeps installs apart. The uid is at most 31 characters for any namespace, so it never hits Grafana's 40-character limit. Alternative considered: `printf "%.40s"` of `<namespace>-envoy-gateway-<base>`. Rejected: from 25 namespace characters on, the truncation cuts into the shared `envoy-gateway-` prefix and the three dashboards get the same uid.

The GrafanaDashboard objects are `integreatly.org/v1alpha1` with `spec.json` and the common labels. A plain string replacement is used rather than `fromJson`/`set`/`toJson`, because the round-trip reorders keys and turns integers into floats, which makes the rendered output hard to diff. `tpl` is never applied: legends contain `{{pod}}`-style Grafana syntax.

### D5. One-time query rewrite and repeatable verification

Two scripts are throw-away. They are not tracked in repository.

- `rewrite-dashboards.py` runs once. It reads the upstream JSON (fetched from the v1.9.3 tag) and writes `dashboards/*.json`:
  - It sets the title, the uid placeholder and the tags. It removes the upstream `id`, `version` and `__inputs`.
  - It replaces the variables:
    - `datasource`: type prometheus, default "Platform Monitoring Promxy".
    - `cluster`: `label_values(envoy_server_live, cluster)`; on the controller dashboard, `label_values(watchable_depth, cluster)`.
    - `namespace`: `label_values(envoy_server_live{cluster="$cluster", gateway!=""}, namespace)`.
    - `gateway`: `label_values(envoy_server_live{cluster="$cluster", namespace="$namespace"}, gateway)`, with `multi: false` and `includeAll: false`.
  - Upstreams dashboard: it renames upstream `cluster` → `envoy_cluster`, `namespace` → `route_namespace` and `resource` → `route`, in both the variable definitions and every expression. Each variable's `label_values` query also gets the cluster, namespace and gateway matchers.
  - Every `envoy_*` metric reference, bare or with `{...}`, gets `cluster="$cluster", namespace="$namespace", gateway="$gateway"` (no gateway on the controller dashboard). Existing `namespace=~"$Namespace"` matchers are removed.
  - `kube_pod_container_resource_limits{...}` becomes:
    `sum(kube_pod_container_resource_limits{cluster="$cluster", namespace="$namespace", resource="memory", container="envoy"} * on (namespace, pod) group_left() max by (namespace, pod) (envoy_server_live{cluster="$cluster", namespace="$namespace", gateway="$gateway"}))`.
- `verify-dashboards.py` is run in the tasks. It walks every `expr` and every templating query and tokenizes metric selectors. It exits non-zero on any of these:
  - an `envoy_*` selector missing a required matcher;
  - a `kube_pod_container_resource_limits` selector without cluster and namespace, or whose enclosing expression has no gateway-filtered `envoy_*` join;
  - a controller selector missing cluster or namespace;
  - a leftover `$Namespace`;
  - a `gateway` variable that is multi-select or includes "All";
  - a uid that is not the placeholder.

The rewritten JSON is committed, and then reviewed in the PR.

Alternative considered: Helm-templating the matchers into the JSON at render time. Rejected: it breaks UI export and round-tripping, and Helm/Grafana brace escaping is error-prone.

### D6. Alert expressions

There is one `PrometheusRule` with group `envoy-gateway.rules`, in the release namespace. `<ns>` stands for the target namespace. A shared selector `S = namespace="<ns>", gateway!="", envoy_cluster_name=~".+route/.+"` limits the rules to our proxies (`gateway!=""`) and to route clusters, so internal clusters such as the stats or xDS clusters are excluded.

| Alert | Expression (`>` value and `for` from values) |
|---|---|
| EnvoyGatewayHighHttp4xxErrorRate | `100 * sum by (gateway, envoy_cluster_name, node) (rate(envoy_cluster_upstream_rq_xx{S, envoy_response_code_class="4"}[2m])) / sum by (gateway, envoy_cluster_name, node) (rate(envoy_cluster_upstream_rq_total{S}[2m])) > T` |
| EnvoyGatewayHighHttp5xxErrorRate | same, with class `"5"` |
| EnvoyGatewayLatencyHigh | `histogram_quantile(0.99, sum by (le, gateway, envoy_cluster_name, node) (rate(envoy_cluster_upstream_rq_time_bucket{S}[2m]))) > T` |
| EnvoyGatewayControllerDown | `absent(up{job="envoy-gateway-controller", namespace="<ns>"} == 1)` |
| EnvoyGatewayXdsSnapshotUpdateFailures | `sum by (namespace) (increase(xds_snapshot_update_total{job="envoy-gateway-controller", namespace="<ns>", status="failure"}[5m])) > 0` |

Each rule has `severity` from values, plus `summary` and `description` annotations that mention the gateway and route. Rules carry no `cluster` matcher, because the in-cluster Prometheus or vmalert evaluates them, as with the Ingress-NGINX rules.

`absent(up == 1)` covers both a target that is down and a target that is missing. The consequence, that the alert fires after Envoy Gateway is uninstalled without this chart, is accepted and documented.

The xDS metric's `status` label values must be confirmed against Envoy Gateway v1.9 source or a live `/metrics` (task 4.x). If `failure` is not the right value, the confirmed value is used. If the update counter has no failure status, `xds_snapshot_create_total` with its failure status is used instead.

### D7. Docs, repo and lint integration

- Add `**/charts/envoy-gateway-monitoring/templates/**` to `.yamlignore`, as for the other charts.
- Add the chart to `.qubership/helm-charts-release-config.yaml` with the same image line as the other entries.
- `CLAUDE.md`: rename the section to a three-chart architecture, add the install order, and add a monitoring `helm template` test step.
- Docs: add a "Monitoring" section to `docs/public/Installation.md` covering prerequisites, install, values, dashboards, alerts, caveats and the compatibility contract. Add a short README mention.

## Risks / Trade-offs

- [Control-plane metric names or labels change in a future Envoy Gateway version] → Panels show "No data", and the xDS alert silently stops matching. Mitigation: the docs say the chart is tested against the same-numbered `envoy-gateway`, and the version-bump checklist includes re-checking controller `/metrics`.
- [`mergeGateways` or an upstream label rename removes `owning-gateway-name`] → Series lose `gateway`, and dashboards and alerts drop them. Mitigation: the label is listed in the documented contract. `verify-dashboards.py` does not catch this, but `helm template` review of the PodMonitor does.
- [`node` in alert grouping multiplies alerts for multi-replica or DaemonSet gateways] → One route that fails on every node raises one alert per node. This is accepted to match the Ingress-NGINX alert behaviour that operators know.
- [Error-rate alerts on low-traffic routes] → A single 5xx on a route with very few requests can exceed 5%. This is accepted to match the Ingress alerts. Thresholds are configurable.
- [Upstream statistics miss Envoy-generated replies] → For example, the 404 for an unmatched route never reaches a cluster. Documented. Downstream panels in the Proxy dashboard still show them.
- [The uid does not show the namespace] → Operators cannot read the namespace from a dashboard URL. Accepted. The docs show how to compute the hash (`printf '%s' <namespace> | sha256sum | cut -c1-16`), and the GrafanaDashboard object's namespace identifies the install.

## Migration Plan

1. Install or upgrade `envoy-gateway` and `envoy-gateway-cr` as today.
2. Confirm that the monitoring-operator CRDs exist (`kubectl get crd podmonitors.monitoring.coreos.com prometheusrules.monitoring.coreos.com grafanadashboards.integreatly.org`).
3. Install `envoy-gateway-monitoring` in the same namespace.