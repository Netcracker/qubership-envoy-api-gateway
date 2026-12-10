# monitoring-alerts Specification

## Purpose

Defines the Prometheus alert rules for Envoy Gateway. Operators are notified of per-route error rates, high latency and control-plane failures, as they were with the Ingress-NGINX alerts.

## Requirements

### Requirement: Per-route alert grouping
Every data-plane alert SHALL aggregate `by (gateway, envoy_cluster_name, node)`. `envoy_cluster_name` has the form `httproute/<namespace>/<name>/rule/<n>` and identifies the route, like the Ingress `ingress` label.

#### Scenario: Alert identifies the route
- **WHEN** a data-plane alert fires
- **THEN** its labels include `gateway`, `envoy_cluster_name` and `node`

### Requirement: High HTTP 4xx error rate alert
The chart SHALL render the alert `EnvoyGatewayHighHttp4xxErrorRate`. It fires when the 2m rate of `envoy_cluster_upstream_rq_xx{envoy_response_code_class="4"}` divided by the rate of `envoy_cluster_upstream_rq_total` exceeds 5%. Defaults are `for: 1m` and `severity: high`.

#### Scenario: 4xx above threshold
- **WHEN** more than 5% of a route's upstream responses are 4xx over 2m, for at least 1m
- **THEN** `EnvoyGatewayHighHttp4xxErrorRate` fires with `severity: high`

### Requirement: High HTTP 5xx error rate alert
The chart SHALL render the alert `EnvoyGatewayHighHttp5xxErrorRate`, built like the 4xx alert with response class `5`. Defaults are a threshold of 5%, `for: 1m` and `severity: high`.

#### Scenario: 5xx above threshold
- **WHEN** more than 5% of a route's upstream responses are 5xx over 2m, for at least 1m
- **THEN** `EnvoyGatewayHighHttp5xxErrorRate` fires with `severity: high`

### Requirement: High latency alert
The chart SHALL render the alert `EnvoyGatewayLatencyHigh`. It fires when the p99 of `envoy_cluster_upstream_rq_time_bucket` over a 2m rate exceeds 3000 ms. Defaults are `for: 2m` and `severity: warning`.

#### Scenario: p99 above threshold
- **WHEN** a route's p99 upstream request time is above 3000 ms for at least 2m
- **THEN** `EnvoyGatewayLatencyHigh` fires with `severity: warning`

### Requirement: Controller down alert
The chart SHALL render the alert `EnvoyGatewayControllerDown`. It fires when no Envoy Gateway controller target in `targetNamespace` is up, including when the target is absent. Defaults are `for: 5m` and `severity: high`.

#### Scenario: Controller not running
- **WHEN** the Envoy Gateway controller pod is not scrapeable for 5m
- **THEN** `EnvoyGatewayControllerDown` fires

#### Scenario: Envoy Gateway removed but monitoring left
- **WHEN** Envoy Gateway is uninstalled but this chart stays installed
- **THEN** `EnvoyGatewayControllerDown` fires, and the documentation states that this is expected and the monitoring chart must be uninstalled too

### Requirement: xDS update failure alert
The chart SHALL render the alert `EnvoyGatewayXdsSnapshotUpdateFailures`. It fires when the controller reports failed xDS snapshot updates within the evaluation window. Defaults are `for: 5m` and `severity: warning`.

#### Scenario: xDS failures reported
- **WHEN** the controller's failed xDS snapshot update counter increases continuously for 5m
- **THEN** `EnvoyGatewayXdsSnapshotUpdateFailures` fires

### Requirement: Configurable alerts
For each alert, the chart SHALL expose values for `enabled`, the threshold where one applies, `for` and `severity`. A disabled alert SHALL NOT be rendered.

#### Scenario: Override threshold and duration
- **WHEN** the chart is rendered with the 5xx threshold set to 10 and its `for` set to 5m
- **THEN** the `EnvoyGatewayHighHttp5xxErrorRate` expression compares against 10% and the rule has `for: 5m`

#### Scenario: Disable an alert
- **WHEN** the chart is rendered with the latency alert disabled
- **THEN** the PrometheusRule contains no `EnvoyGatewayLatencyHigh` rule

### Requirement: Documented alert caveats
The documentation SHALL state that the cluster (upstream) statistics used by the error-rate alerts do not count replies that Envoy generates itself, for example a 404 when no route matches. Only the downstream statistics (`envoy_http_downstream_rq_xx`) count them.

#### Scenario: Caveat documented
- **WHEN** a reader opens the alerts section of the monitoring documentation
- **THEN** it explains the upstream versus downstream statistics caveat and the absent-target behaviour of the controller alert
