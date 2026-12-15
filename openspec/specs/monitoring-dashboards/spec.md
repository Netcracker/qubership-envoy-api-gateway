# monitoring-dashboards Specification

## Purpose

Defines the Grafana dashboards delivered for Envoy Gateway: their identity, variables and query filtering. Operators get per-gateway visibility of proxies, routes, upstreams and the controller, comparable to the Ingress-NGINX dashboards.

## Requirements

### Requirement: Three owned dashboards
The chart SHALL deliver exactly three GrafanaDashboard resources, one per JSON file in the chart's `dashboards/` directory. Their titles SHALL be "Envoy Gateway / Proxy", "Envoy Gateway / Routes and Upstreams" and "Envoy Gateway / Controller". Rate-limit and resources-monitor dashboards SHALL NOT be delivered.

#### Scenario: Dashboards rendered
- **WHEN** `helm template` is run with default values
- **THEN** three GrafanaDashboard objects are rendered with the three titles above

### Requirement: Namespace-scoped dashboard uids
Each dashboard uid SHALL be `egw-<short base>-<hash>`, where `<hash>` is the first 16 hex characters of the SHA-256 of the release namespace. The short bases are `proxy`, `upstreams` and `controller`. The uid SHALL NOT exceed Grafana's 40-character limit for any namespace length, and SHALL NOT be truncated.

#### Scenario: Two installs share one Grafana
- **WHEN** the chart is installed in namespaces `gateway-system` and `gateway-b`
- **THEN** the proxy dashboards have uids `egw-proxy-6f67fb7193c8824c` and `egw-proxy-6b50aa717d052896` and do not overwrite each other

#### Scenario: Long namespace
- **WHEN** the release namespace is `envoy-gateway-system-production` (31 characters)
- **THEN** the three uids are `egw-proxy-cd36dceb633249a6`, `egw-upstreams-cd36dceb633249a6` and `egw-controller-cd36dceb633249a6`, all distinct and at most 40 characters

### Requirement: Dashboard tags
Each dashboard SHALL be tagged `k8s` and `envoy-gateway`.

#### Scenario: Tags present
- **WHEN** any of the three dashboards is rendered
- **THEN** its JSON `tags` contain `k8s` and `envoy-gateway`

### Requirement: Dashboard variables
Every dashboard SHALL define the variables `datasource` (type prometheus, default "Platform Monitoring Promxy"), `cluster` and `namespace`. The proxy and upstreams dashboards SHALL also define a single-select `gateway` variable with no "All" option. The controller dashboard SHALL NOT define `gateway`.

#### Scenario: Gateway variable is single-select
- **WHEN** an operator opens "Envoy Gateway / Proxy"
- **THEN** the `gateway` variable allows only one value, offers no "All" option, and lists one entry per Gateway with scraped proxies

#### Scenario: Cluster variable present
- **WHEN** an operator opens any of the three dashboards
- **THEN** a `cluster` variable is available, as required by the platform monitoring contract

### Requirement: Upstream route variables do not clash with platform variables
The upstreams dashboard SHALL NOT reuse the names `cluster` or `namespace` for its route filters. Its Envoy cluster, route namespace and route filters SHALL be named `envoy_cluster`, `route_namespace` and `route`. The `rule` filter keeps its name.

#### Scenario: Route filters renamed
- **WHEN** an operator opens "Envoy Gateway / Routes and Upstreams"
- **THEN** `cluster` and `namespace` refer to the Kubernetes cluster and the Envoy Gateway namespace, and the route filters are `envoy_cluster`, `route_namespace`, `route` and `rule`

### Requirement: Every Envoy query filters by cluster, namespace and gateway
Every `envoy_*` selector in the proxy and upstreams dashboards SHALL include `cluster="$cluster"`, `namespace="$namespace"` and `gateway="$gateway"`. Every `kube_pod_container_resource_limits` selector SHALL include `cluster` and `namespace`, and SHALL be restricted to the selected gateway's pods by a join on `pod` with a gateway-filtered `envoy_*` series. Controller selectors SHALL include `cluster` and `namespace`.

#### Scenario: Verification pass
- **WHEN** the dashboard verification check runs over `dashboards/*.json`
- **THEN** it fails if any `envoy_*` selector in the proxy or upstreams dashboard lacks any of the three matchers, if any `kube_pod_container_resource_limits` selector lacks `cluster`, `namespace` or the gateway-filtered join, or if any controller selector lacks `cluster` or `namespace`

#### Scenario: Resource limits limited to the selected gateway
- **WHEN** an operator selects `default-external-gateway` and views a memory panel that compares usage to the container limit
- **THEN** the limit shown is the sum over the external gateway's proxy pods only

#### Scenario: Istio series excluded
- **WHEN** Istio Envoy series with the same metric names exist in the same Prometheus
- **THEN** no proxy or upstreams panel includes them, because those series lack the `gateway` label

### Requirement: Latency units
Panels that show Envoy histogram latencies SHALL treat the values as milliseconds.

#### Scenario: Latency panel unit
- **WHEN** a latency panel based on an `envoy_*_time_bucket` histogram is displayed
- **THEN** its unit is milliseconds
