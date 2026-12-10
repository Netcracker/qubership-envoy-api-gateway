# metrics-scraping Specification

## Purpose

Defines which Envoy Gateway pods the platform monitoring stack scrapes, how they are scraped, and which target labels identify each data plane, while keeping other Envoy deployments such as Istio out.

## Requirements

### Requirement: Scrape all Envoy Gateway proxies in the target namespace
The chart SHALL render a proxy PodMonitor that selects pods labelled `app.kubernetes.io/name: envoy`, `app.kubernetes.io/component: proxy` and `app.kubernetes.io/managed-by: envoy-gateway` in the namespace `targetNamespace`. Each Gateway on our GatewayClasses SHALL be covered with no per-Gateway configuration.

#### Scenario: Default gateways scraped
- **WHEN** the chart is installed with default values in the Envoy Gateway namespace
- **THEN** the proxy pods of `default-internal-gateway` and `default-external-gateway` become scrape targets

#### Scenario: Additional gateway scraped automatically
- **WHEN** a new Gateway on one of our GatewayClasses is created after the chart is installed
- **THEN** its proxy pods become scrape targets without any chart change

### Requirement: Namespace isolation from other Envoys
The proxy and controller PodMonitors SHALL use `namespaceSelector.matchNames: [ <targetNamespace> ]`. They SHALL NOT use `namespaceSelector.any: true`. `targetNamespace` SHALL default to the release namespace.

#### Scenario: Istio sidecars not scraped
- **WHEN** Istio or another Envoy-based component runs in a namespace other than `targetNamespace`
- **THEN** none of its pods are scrape targets of this chart's PodMonitors

#### Scenario: Overridden target namespace
- **WHEN** the chart is rendered with `targetNamespace: envoy-gw`
- **THEN** both PodMonitors have `namespaceSelector.matchNames: [ envoy-gw ]`

#### Scenario: Default target namespace
- **WHEN** the chart is rendered with `targetNamespace` unset and release namespace `gateway-system`
- **THEN** both PodMonitors have `namespaceSelector.matchNames: [ gateway-system ]`

### Requirement: Proxy scrape endpoint
The proxy PodMonitor SHALL scrape port `metrics` at path `/stats/prometheus` with interval `30s` and scrape timeout `10s`.

#### Scenario: Proxy endpoint settings
- **WHEN** `helm template` is run with default values
- **THEN** the proxy PodMonitor endpoint has `port: metrics`, `path: /stats/prometheus`, `interval: 30s` and `scrapeTimeout: 10s`

### Requirement: Gateway and node target labels
Every proxy series SHALL carry a `gateway` label with the value of the pod label `gateway.envoyproxy.io/owning-gateway-name`, and a `node` label with the pod's node name. Both are set by relabeling.

#### Scenario: Internal and external gateways distinguishable
- **WHEN** the default internal and external proxies are scraped
- **THEN** their series have `gateway="default-internal-gateway"` and `gateway="default-external-gateway"` respectively, and each series has a `node` label

### Requirement: Configurable metric relabelings for cardinality control
The proxy PodMonitor SHALL apply the list from the `metricRelabelings` value as `metricRelabelings`. The default SHALL be empty.

#### Scenario: Drop rule applied
- **WHEN** the chart is rendered with `metricRelabelings` containing a `drop` action for `envoy_listener_.*`
- **THEN** the proxy PodMonitor endpoint contains that rule under `metricRelabelings`

#### Scenario: Default has no metric relabelings
- **WHEN** the chart is rendered with default values
- **THEN** the proxy PodMonitor endpoint has no `metricRelabelings`, or an empty list

### Requirement: Scrape the Envoy Gateway controller
The chart SHALL render a controller PodMonitor that selects pods labelled `control-plane: envoy-gateway` in `targetNamespace`. It SHALL scrape port `metrics` at path `/metrics` with interval `30s`. It SHALL NOT select proxy, certgen or pre-upgrade job pods.

#### Scenario: Controller scraped
- **WHEN** the chart is installed in the Envoy Gateway namespace
- **THEN** the Envoy Gateway controller pod is a scrape target on `/metrics`, and no proxy pod is a target of the controller PodMonitor
