# Envoy API Gateway Helm Chart

The current Helm chart is based on the [https://github.com/envoyproxy/gateway](https://github.com/envoyproxy/gateway).

# Overview

The Gateway concept is described in the following page: [Gateway API](https://gateway-api.sigs.k8s.io/). Basically, it is a new generation of Kubernetes Ingress, Load Balancing, and Service Mesh. In comparing with Ingress controller, Gateway controller is more flexible, secure, and mature. The Gateway allows to manage HTTP, gRPC, TCP, and UDP endpoints. Envoy Gateway one of the Gateway API implementation. It dynamically creates the Kubernetes resources that send traffic to backend application.

The repository contains three Helm charts, installed in this order into the same namespace:

* `charts/envoy-gateway` — the Envoy Gateway controller and CRDs.
* `charts/envoy-gateway-cr` — GatewayClasses, Gateways, EnvoyProxies and traffic policies.
* `charts/envoy-gateway-monitoring` — PodMonitors, Grafana dashboards and alert rules for Envoy Gateway. It requires the monitoring-operator CRDs (`PodMonitor`, `PrometheusRule`, `GrafanaDashboard`) and can be installed later, once monitoring is available. See [Monitoring](docs/public/Installation.md#monitoring).

* [Installation Guide](docs/public/Installation.md)
* [Troubleshooting Guide](docs/public/Troubleshooting.md)
