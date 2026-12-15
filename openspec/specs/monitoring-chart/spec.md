# monitoring-chart Specification

## Purpose

Defines how the `envoy-gateway-monitoring` Helm chart is packaged, installed and released, and the compatibility contract it keeps with the Envoy Gateway charts and monitoring-operator.

## Requirements

### Requirement: Separate installable monitoring chart
The repository SHALL provide a third Helm chart `charts/envoy-gateway-monitoring/`. It is installed independently of, and after, `envoy-gateway` and `envoy-gateway-cr`. Installing it SHALL NOT change any resource rendered by the other two charts.

#### Scenario: Install after Envoy Gateway is running
- **WHEN** `envoy-gateway` and `envoy-gateway-cr` are installed and the monitoring-operator CRDs exist
- **THEN** `helm install` of `envoy-gateway-monitoring` succeeds and creates only PodMonitor, PrometheusRule and GrafanaDashboard resources

#### Scenario: Existing charts are untouched
- **WHEN** `helm template` is run for `envoy-gateway` and `envoy-gateway-cr` with default values before and after this change
- **THEN** the rendered manifests are identical

### Requirement: Monitoring CR API versions
The chart SHALL render `PodMonitor` and `PrometheusRule` as `monitoring.coreos.com/v1` and `GrafanaDashboard` as `integreatly.org/v1alpha1`. It SHALL NOT render any Deployment, StatefulSet, DaemonSet, Service or other workload for Prometheus, Grafana, Loki, Tempo, Fluent Bit or another addon.

#### Scenario: Rendered kinds
- **WHEN** `helm template` is run with default values
- **THEN** every rendered object has one of the kinds `PodMonitor`, `PrometheusRule` or `GrafanaDashboard` with the API versions above

### Requirement: Fail loudly when monitoring CRDs are missing
The chart SHALL NOT use `.Capabilities` or any other CRD-detection guard to skip resources. If the monitoring-operator CRDs are absent, the Helm install or upgrade SHALL fail.

#### Scenario: CRDs absent
- **WHEN** the chart is installed into a cluster without the `PodMonitor`, `PrometheusRule` or `GrafanaDashboard` CRDs
- **THEN** the Helm release fails with an error naming the missing kind, and no resources are silently skipped

#### Scenario: Offline rendering
- **WHEN** `helm template` is run without cluster access
- **THEN** all monitoring resources are rendered

### Requirement: Common labels on every resource
Every resource rendered by the chart SHALL carry `app.kubernetes.io/component: monitoring`, `app.kubernetes.io/part-of` set from `APPLICATION_NAME`, and `app.kubernetes.io/managed-by` set from `MANAGED_BY`. These follow the same values convention as `envoy-gateway-cr`.

#### Scenario: Default labels
- **WHEN** `helm template` is run with default values
- **THEN** every object has `app.kubernetes.io/component: monitoring`, `app.kubernetes.io/part-of: envoy-api-gateway` and `app.kubernetes.io/managed-by: saasDeployer`

### Requirement: Values schema validation
The chart SHALL ship a `values.schema.json` that covers every key in `values.yaml`, including types for `targetNamespace`, alert thresholds and durations, and `metricRelabelings`.

#### Scenario: Invalid threshold type
- **WHEN** `helm template` is run with an alert threshold set to a non-numeric string
- **THEN** Helm rejects the values with a schema validation error

### Requirement: Release alignment
The chart SHALL be released by the existing release workflow under the name `qubership-envoy-gateway-monitoring`, with the same version as `envoy-gateway` and `envoy-gateway-cr`. It SHALL be included in the transfer image.

#### Scenario: Release config
- **WHEN** the release workflow reads `.qubership/helm-charts-release-config.yaml`
- **THEN** it finds a `qubership-envoy-gateway-monitoring` entry that points at `charts/envoy-gateway-monitoring/Chart.yaml` and `values.yaml`

### Requirement: Documented compatibility contract
The documentation SHALL state that the chart is tested against the same-numbered `envoy-gateway` chart, with no enforced version check. It SHALL list the upstream contract the chart depends on: proxy and controller pod labels, the owning-gateway label, metrics port 19001, the metrics paths, and the target namespace. It SHALL warn that control-plane metric names may change between Envoy Gateway versions, which shows as "No data" panels.

#### Scenario: Compatibility section present
- **WHEN** a reader opens the monitoring section of the installation documentation
- **THEN** it contains the prerequisites (monitoring-operator CRDs), the install order, the values table and the compatibility contract
