# Installation Guide

This guide provides information on the installation procedure for Envoy API Gateway.

## Installation Prerequisites

The installation prerequisites are listed below.

* Kubernetes cluster version 1.29+
* Cluster admin permissions

**Warning**: Currently, OCP4 is not supported due to the changes in OCP4.19. The Envoy Gateway usage on OCP4 previous to 4.19 leads to complete Envoy Gateway removal during the upgrade from 4.18 to 4.19. Check RedHat documentation for more information.

## Charts Structure

The current Helm Chart consists of three separate charts. The first one is a community Envoy Gateway, that manages only Envoy Gateway controller. The second chart is a set of custom resources: `EnvoyProxies`, `GatewayClasses`, `Gateways`, and so on. The third chart delivers monitoring for Envoy Gateway: `PodMonitors`, `GrafanaDashboards` and a `PrometheusRule` (see [Monitoring](#monitoring)). The folder structure is as follows:

```shell
charts/
├── envoy-gateway
│   ├── charts
│   │   └── gateway-helm
│   │       ├── crds
│   │       │   └── generated
│   │       └── templates
│   ├── resource-profiles
│   └── templates
├── envoy-gateway-cr
│   ├── resource-profiles
│   └── templates
└── envoy-gateway-monitoring
    ├── dashboards
    └── templates
```

The `envoy-gateway` chart must be installed at first. Only after that it's possible to install the `envoy-gateway-cr` chart. The `envoy-gateway-monitoring` chart is installed last, once the monitoring-operator CRDs exist in the cluster; it can also be installed at any time later. All charts should be installed in the same namespace.

## Installation via Helm

The installation procedure via Helm is given below.

1. Create namespace for Envoy Gateway, for example:

```sh
kubectl create ns gateway-system
```

2. Navigate in `envoy-gateway` directory and change the configuration in `values.yaml` as it is needed. Full values options list is described in [Values](#envoy-gateway-chart-values) section.
3. Run the installation of the Envoy Gateway chart:

```sh
helm install envoy-gateway . -n gateway-system
```

4. Navigate in `envoy-gateway-cr` directory and change the configuration in `values.yaml` as it is needed. Full values options list is described in [CR Values](#envoy-gateway-cr-chart-values) section.
5. Run the installation of the Custom Resources chart:

```sh
helm install envoy-gateway-cr . -n gateway-system
```

6. Install monitoring. Check the [Monitoring Prerequisites](#monitoring-prerequisites), navigate in `envoy-gateway-monitoring` directory and change the configuration in `values.yaml` as it is needed. Full values options list is described in [Monitoring Values](#envoy-gateway-monitoring-chart-values) section.
7. Run the installation of the Monitoring chart:

```sh
helm install envoy-gateway-monitoring . -n gateway-system
```

### `envoy-gateway` Chart Values

The `envoy-gateway` values are specified in the below table. The chart wraps the community `gateway-helm` chart, so all keys in this table must be nested under the top-level `gateway-helm` key, e.g. `deployment.priorityClassName` is set as `gateway-helm.deployment.priorityClassName`.

| Key | Type | Default | Description |
| ----- | ------ | --------- | ------------- |
| certgen | object | See the example below | Generates certificates required by EnvoyGateway. For custom certificates, generate them from your CA and store them in a Secret mounted to the component. |
| config.envoyGateway | object | `{"extensionApis":{},"gateway":{"controllerName":"gateway.envoyproxy.io/gatewayclass-controller"},"logging":{"level":{"default":"info"}},"provider":{"type":"Kubernetes"}}` | EnvoyGateway configuration. Visit [](https://gateway.envoyproxy.io/docs/api/extension_types/#envoygateway) to view all options. |
| createNamespace | bool | `false` | |
| deployment.annotations | object | `{}` | |
| deployment.envoyGateway.image.repository | string | `""` | |
| deployment.envoyGateway.image.tag | string | `""` | |
| deployment.envoyGateway.imagePullPolicy | string | `""` | |
| deployment.envoyGateway.imagePullSecrets | list | `[]` | |
| deployment.envoyGateway.resources.limits.memory | string | `"1024Mi"` | |
| deployment.envoyGateway.resources.requests.cpu | string | `"100m"` | |
| deployment.envoyGateway.resources.requests.memory | string | `"256Mi"` | |
| deployment.envoyGateway.securityContext.allowPrivilegeEscalation | bool | `false` | |
| deployment.envoyGateway.securityContext.capabilities.drop[0] | string | `"ALL"` | |
| deployment.envoyGateway.securityContext.privileged | bool | `false` | |
| deployment.envoyGateway.securityContext.readOnlyRootFilesystem | bool | `true` | |
| deployment.envoyGateway.securityContext.runAsGroup | int | `65532` | |
| deployment.envoyGateway.securityContext.runAsNonRoot | bool | `true` | |
| deployment.envoyGateway.securityContext.runAsUser | int | `65532` | |
| deployment.envoyGateway.securityContext.seccompProfile.type | string | `"RuntimeDefault"` | |
| deployment.pod.affinity | object | `{}` | |
| deployment.pod.annotations."prometheus.io/port" | string | `"19001"` | |
| deployment.pod.annotations."prometheus.io/scrape" | string | `"true"` | |
| deployment.pod.labels | object | `{}` | |
| deployment.pod.nodeSelector | object | `{}` | |
| deployment.pod.tolerations | list | `[]` | |
| deployment.pod.topologySpreadConstraints | list | `[]` | |
| deployment.ports[0].name | string | `"grpc"` | |
| deployment.ports[0].port | int | `18000` | |
| deployment.ports[0].targetPort | int | `18000` | |
| deployment.ports[1].name | string | `"ratelimit"` | |
| deployment.ports[1].port | int | `18001` | |
| deployment.ports[1].targetPort | int | `18001` | |
| deployment.ports[2].name | string | `"wasm"` | |
| deployment.ports[2].port | int | `18002` | |
| deployment.ports[2].targetPort | int | `18002` | |
| deployment.ports[3].name | string | `"metrics"` | |
| deployment.ports[3].port | int | `19001` | |
| deployment.ports[3].targetPort | int | `19001` | |
| deployment.priorityClassName | string | `nil` | |
| deployment.replicas | int | `1` | |
| global.imagePullSecrets | list | `[]` | Global override for image pull secrets |
| global.imageRegistry | string | `""` | Global override for image registry |
| global.images.envoyGateway.image | string | `envoyproxy/gateway:v1.9.5` | |
| global.images.envoyGateway.pullPolicy | string | `IfNotPresent` | |
| global.images.envoyGateway.pullSecrets | list | `[]` | |
| global.images.ratelimit.image | string | `"envoyproxy/ratelimit:a7a61514"` | |
| global.images.ratelimit.pullPolicy | string | `"IfNotPresent"` | |
| global.images.ratelimit.pullSecrets | list | `[]` | |
| hpa.behavior | object | `{}` | |
| hpa.enabled | bool | `false` | |
| hpa.maxReplicas | int | `1` | |
| hpa.metrics | list | `[]` | |
| hpa.minReplicas | int | `1` | |
| kubernetesClusterDomain | string | `"cluster.local"` | |
| podDisruptionBudget.minAvailable | int | `0` | |
| service.annotations | object | `{}` | |
| service.trafficDistribution | string | `""` | |
| topologyInjector.annotations | object | `{}` | |
| topologyInjector.enabled | bool | `true` | |

**`certgen` default value:**

```yaml
certgen:
  job:
    affinity: {}
    annotations: {}
    nodeSelector: {}
    resources: {}
    securityContext:
      allowPrivilegeEscalation: false
      capabilities:
        drop:
          - ALL
      privileged: false
      readOnlyRootFilesystem: true
      runAsGroup: 65532
      runAsNonRoot: true
      runAsUser: 65532
      seccompProfile:
        type: RuntimeDefault
    tolerations: []
    ttlSecondsAfterFinished: 30
  rbac:
    annotations: {}
    labels: {}
```

### `envoy-gateway-cr` Chart Values

The `envoy-gateway-cr` values are specified in the below table.

| Key | Type | Default | Description |
| ----- | ------ | --------- | ------------- |
| gatewayClasses | object | See the example below | Describes default (`internal` and `external`) GatewayClasses |
| defaultGateways | object | See the example below | Describes default (`internal` and `external`) Gateways |
| upgradeJob | object | `{"pullPolicy":"IfNotPresent","resources":{"requests":{"cpu":"100m","memory":"128Mi"}},"nodeSelector":{"kubernetes.io/os":"linux"},"tolerations":[],"securityContext":{"runAsNonRoot":true,"allowPrivilegeEscalation":false,"readOnlyRootFilesystem":true,"capabilities":{"drop":["ALL"]},"seccompProfile":{"type":"RuntimeDefault"}}}` | Describes pre-upgrade job properties |
| global.images.envoyGateway.image | string | `"envoyproxy/gateway:v1.9.5"` | |
| global.images.envoy.image | string | `"envoyproxy/envoy:distroless-v1.39.6"` | |
| global.images.ratelimit.image | string | `"envoyproxy/ratelimit:a7a61514"` | |
| global.images.kubectl.image | string | `"ghcr.io/netcracker/qubership-docker-kubectl:0.0.13"` | |
| config.envoyGateway | object | `{"gateway":{"controllerName":"gateway.envoyproxy.io/gatewayclass-controller"},"provider":{"type":"Kubernetes"}}` | EnvoyGateway configuration. Must be equal to `envoy-gateway` values.yaml |

**`gatewayClasses` default value:**

```yaml
gatewayClasses:
  internal:
    name: internal
    envoyProxy:
      name: internal
      logging: warn
    envoyDeployment:
      daemonset: false
      replicas: 1
      resources:
        requests:
          cpu: 150m
          memory: 640Mi
        limits:
          cpu: 500m
          memory: 1Gi
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop:
            - ALL
        readOnlyRootFilesystem: true
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      tmpSizeLimit: 100Mi
      priorityClassName: ""
    envoyService:
      type: ClusterIP
      name: ""
      externalTrafficPolicy: Local
  external:
    name: external
    envoyProxy:
      name: external
      logging: warn
    envoyDeployment:
      daemonset: false
      replicas: 1
      resources:
        requests:
          cpu: 150m
          memory: 640Mi
        limits:
          cpu: 500m
          memory: 1Gi
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop:
            - ALL
        readOnlyRootFilesystem: true
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      tmpSizeLimit: 100Mi
      tolerations: []
      nodeSelector: {}
      priorityClassName: ""
    envoyService:
      type: LoadBalancer
      name: ""
      externalTrafficPolicy: Local
      httpNodePort: 0
      httpsNodePort: 0
    ingress:
      create: false
      name: alb
      annotations:
        kubernetes.io/ingress.class: alb
        alb.ingress.kubernetes.io/load-balancer-name: alb
        alb.ingress.kubernetes.io/scheme: internal
        alb.ingress.kubernetes.io/target-type: ip
        alb.ingress.kubernetes.io/healthcheck-port: "19002"
        alb.ingress.kubernetes.io/healthcheck-path: /healthz
```

**`defaultGateways` default value:**

```yaml
defaultGateways:
  internal:
    name: default-internal-gateway
    httpPort: 80
    httpsPort: ""
    secret:
      create: false
      name: internal-certificate
  external:
    name: default-external-gateway
    proxyProtocol: true
    underscoresAction: RejectRequest
    ctpName: enable-proxy-protocol
    ctpSpec:
      path:
        escapedSlashesAction: KeepUnchanged
        disableMergeSlashes: true
    httpPort: 80
    httpsPort: ""
    secret:
      create: false
      name: external-certificate
    tcp: []
    udp: []
    hostPorts: false
```

#### HTTPS Listeners

HTTPS listeners are **optional**.  
- Set `defaultGateways.internal.httpsPort` or `defaultGateways.external.httpsPort` to `""` to disable HTTPS.  
- TLS secrets are created **only if HTTPS is enabled** and `secret.create=true`.

Example:

```yaml
defaultGateways:
  external:
    httpsPort: ""  # disables HTTPS
    secret:
      create: true  # will be ignored if httpsPort is empty
```

#### HTTPS Listeners Certificates

HTTPS listeners certificates are optional. Certificates are managed by `secret.create` options in
`defaultGateways.internal` and `defaultGateways.external` sections.  
- Secrets will be created **only if** HTTPS listener is enabled (`httpsPort` is not empty) **and** `secret.create=true`.  
- Set `httpsPort` to `""` to disable HTTPS and skip secret creation.
- Certificates (`crt` and `key`) must be single-line Base64 strings if `secret.create=true`.

#### TLS Listeners

TLS listeners are required to set the `passthrough` type of HTTPS proxing on external `Gateway`, for example:

```yaml
defaultGateways:
  external:
    tls:
      - name: tls-1
        port: 443
        hostname: namespace-3.cluster.example
        namespaceLabel:
          kubernetes.io/metadata.name: namespace-3
```

* `port` could be the same as HTTPS listener port, if they are used at the same time. Pay attention to the existing [issue](https://github.com/envoyproxy/gateway/issues/7866)
* `namespaceLabel` could be `key: value` notation to allow particular namespaces label or `All` string to allow routes from all of the namespaces.

#### TCP and UDP Listeners Settings

It is possible to set TCP and UDP listeners on `external` gateway. For instance:

```yaml
defaultGateways:
  external:
    tcp:
      - name: sftp
        namespaceLabel:
          kubernetes.io/metadata.name: namespace-1
        port: 2222
```

As the result, the following listener will be created inside the external `Gateway`:

```yaml
listeners:
  - allowedRoutes:
      kinds:
      - group: gateway.networking.k8s.io
        kind: TCPRoute
      namespaces:
        from: Selector
        selector:
          matchLabels:
            kubernetes.io/metadata.name: namespace-1
    name: sftp
    port: 2222
    protocol: TCP
```

**Note**: The `port` option value must be unique within the protocol description.

#### ClientTrafficPolicy

The [ClientTrafficPolicy](https://gateway.envoyproxy.io/docs/api/extension_types/#clienttrafficpolicy) allows the user to configure the behavior of the connection between the downstream client and Envoy Proxy listener. Currently it's possible to manage only the following options:

```yaml
defaultGateways:
  external:
    proxyProtocol: true
    underscoresAction: RejectRequest
    ctpName: enable-proxy-protocol
    ctpSpec:
      path:
        escapedSlashesAction: KeepUnchanged
        disableMergeSlashes: true
      timeout:
        http:
          idleTimeout: 1h
          requestReceivedTimeout: 30s
          streamIdleTimeout: 5m  
```

* `proxyProtocol` enables and disables the ProxyProtocol. It affects all of the HTTP, TLS, and TCP routes that are attached to the Gateway
* `underscoresAction` defines the actions under the HTTP Headers with underscores
* `ctpName` sets the name of resource
* `ctpSpec` set all of the `ClientTrafficPolicy` [spec](https://gateway.envoyproxy.io/docs/api/extension_types/#clienttrafficpolicyspec). It overrides the `proxyProtocol` and `underscoresAction` options if they are set in both parts. Custom `ctpSpec` values are merged with the chart defaults, so setting e.g. `timeout` keeps the default `path` section. By default, `ctpSpec` contains only the `path` section, which makes Envoy Gateway handle request paths like Ingress-NGINX:
  * `path.escapedSlashesAction: KeepUnchanged` passes encoded slashes and backslashes (`%2F`, `%2f`, `%5C`, `%5c`) to the backend as is. Other options are `RejectRequest`, `UnescapeAndForward`, and `UnescapeAndRedirect` (the Envoy Gateway default, which decodes `%2F` and redirects the client to the decoded path)
  * `path.disableMergeSlashes: true` keeps adjacent slashes, so `/a//b` reaches the backend unchanged. Set it to `false` to let Envoy merge them into `/a/b`

**Note**: Only one ClientTrafficPolicy could be attached to particular Gateway, so if the you are going to use some custom ClientTrafficPolicy the default one must be deleted

#### BackendTrafficPolicy

The [BackendTrafficPolicy](https://gateway.envoyproxy.io/docs/api/extension_types/#backendtrafficpolicy) configures the behavior of connections between Envoy Proxy and backend services. A single policy is created by default and attached to the external Gateways. Basically, it makes external Gateway works similar to the Ingress Nginx.

Default configuration:

```yaml
defaultGateways:
  external:
    btpName: default-backend-traffic-policy
    btpSpec:
      timeout:
        tcp:
          connectTimeout: 60s
        http:
          requestTimeout: 0s
          streamIdleTimeout: 60s
```

* `btpName` sets the name of the resource.
* `btpSpec` sets the full `BackendTrafficPolicy` [spec](https://gateway.envoyproxy.io/docs/api/extension_types/#backendtrafficpolicyspec).

**Note**: Only one BackendTrafficPolicy can be attached to a particular Gateway at a time.

#### Deployments and DaemonSets

It's possible to use `DaemonSets` instead of `Deployments` resources for Envoy processes.

If the options are set as the following:

```yaml
gatewayClasses:
  internal:
    envoyDeployment:
      daemonset: true
  external:
    envoyDeployment:
      daemonset: true
```

the `DaemonSets` will be created:

```shell
$ kubectl -n gateway-system get daemonset
NAME                                                    DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR   AGE
envoy-envoy-gateway-default-external-gateway-11a05f95   3         3         2       3            2           <none>          33s
envoy-envoy-gateway-default-internal-gateway-f9db644f   3         3         2       3            2           <none>          33s
```

#### Service Naming and Annotations

The `Services` that are being created during `Gateways` reconciliation has randomized name e.g.:

```shell
$ kubectl -n gateway-system get svc | grep 'gateway-system'
envoy-gateway-system-default-external-gateway-6069cdbe   ClusterIP      172.30.11.71     <none>        80:32285/TCP                                       14d
envoy-gateway-system-default-internal-gateway-0bc2c140   ClusterIP      172.30.173.43    <none>        80/TCP                                             14d
```

When it's needed to refer to the `Service` its name could be set like the following:

```yaml
gatewayClasses:
  internal:
    name: external
    envoyService:
      name: "external"
```

Also `Service` could have custom annotations. It's useful in public clouds installations, e.g.:

```yaml
gatewayClasses:
  external:
    envoyService:
      annotations:
        service.beta.kubernetes.io/azure-load-balancer-internal: "true"
```

The `service.beta.kubernetes.io/azure-load-balancer-internal: "true"` annotation creates non-public Load Balancer for the particular `Service` in Azure infrastructure.

#### HostPorts

There is a possibility to use `hostPort` on Envoy pods. It's more convenient way to send traffic from load balancer to `hostPort` instead of `nodePort`, because `hostPort` is not changed after `Pod` recreation.

The `values.yaml` part example is as follows:

```yaml
defaultGateways:
  external:
    hostPorts: true
```

By default, host ports are the same as listener ports, except when listener port is lower than 1000, in this case default hostPort will be listener port plus 10000. It makes `containerPort` and `hostPort` equal. HostPorts doesn't work for `tls` listeners.

#### NodePorts

The external `Gateway` could be exposed as a `NodePort` Service on particular node ports. It's useful when an external load balancer sends traffic to the fixed node ports, because by default node ports are assigned randomly by Kubernetes.

The `values.yaml` part example is as follows:

```yaml
gatewayClasses:
  external:
    envoyService:
      type: NodePort
      httpNodePort: 30080
      httpsNodePort: 30443
defaultGateways:
  external:
    httpPort: 80
    httpsPort: 443
```

* `httpNodePort` and `httpsNodePort` are applied only if `type` is `NodePort`. The value `0` means the node port is assigned by Kubernetes.
* `httpsNodePort` is applied only if the HTTPS listener is enabled (`defaultGateways.external.httpsPort` is not empty).
* Node ports must be within the cluster node port range (`30000-32767` by default) and must not be used by other `Services`.
* With the default `externalTrafficPolicy: Local` only the nodes running Envoy pods accept traffic on the node ports.

#### Gateway Configuration

The `config` section must be the same as described in `envoy-gateway` chart. The default version is the following:

```yaml
config:
  envoyGateway:
    gateway:
      controllerName: gateway.envoyproxy.io/gatewayclass-controller
    provider:
      type: Kubernetes
```

**Notes**:
* The `controllerName` is quite important parameter because the Envoy Gateway controller identifies the resources such as Gateways, HTTPRoutes that it must process through that option. The best practice is to isolate different Envoy Gateway controllers by unique `controllerName`.
* The `controllerName` field is immutable, so it can't be changed during the `helm upgrade`. Only GatewayClass resource removal works in this case.

### Multiple Controllers on the Same Cluster

Several Envoy Gateway controllers must be separated from one another. You can do this by ensuring the following:

* The controllers must be installed into separated namespaces.
* The `controllerName` must be uniq for each controller. That parameter must be set in both charts. For instance, the first `envoy-gateway`:

```yaml
gateway-helm:
  config:
    envoyGateway:
      gateway:
        controllerName: gateway.envoyproxy.io/gatewayclass-controller-1
```

the first `envoy-gateway-cr`:

```yaml
config:
  envoyGateway:
    gateway:
      controllerName: gateway.envoyproxy.io/gatewayclass-controller-1
```

the second `envoy-gateway`:

```yaml
gateway-helm:
  config:
    envoyGateway:
      gateway:
        controllerName: gateway.envoyproxy.io/gatewayclass-controller-2
```

the second `envoy-gateway-cr`:

```yaml
config:
  envoyGateway:
    gateway:
      controllerName: gateway.envoyproxy.io/gatewayclass-controller-2
```

* The GatewayClasses must have unique names. For instance, the first `envoy-gateway-cr`:

```yaml
gatewayClasses:
  internal:
    name: internal-1
  external:
    name: external-1
```

the second `envoy-gateway-cr`:

```yaml
gatewayClasses:
  internal:
    name: internal-2
  external:
    name: external-2
```

### `envoy-gateway-monitoring` Chart Values

The `envoy-gateway-monitoring` values are specified in the below table. The values are validated by `values.schema.json`, so for example a non-numeric threshold or a malformed duration makes `helm install` fail.

| Key | Type | Default | Description |
| ----- | ------ | --------- | ------------- |
| SERVICE_NAME | string | `"envoy-gateway"` | Prefix of the resource names, also used in the `app.kubernetes.io/instance` label |
| MANAGED_BY | string | `"saasDeployer"` | Value of the `app.kubernetes.io/managed-by` label |
| APPLICATION_NAME | string | `"envoy-api-gateway"` | Value of the `app.kubernetes.io/part-of` label |
| targetNamespace | string | `""` | Namespace where Envoy Gateway runs. Empty means the release namespace. Only pods in this namespace are scraped, and the alerts match only this namespace |
| podMonitor.proxy.enabled | bool | `true` | Create the PodMonitor for the Envoy proxies |
| podMonitor.proxy.interval | string | `"30s"` | Proxy scrape interval |
| podMonitor.proxy.scrapeTimeout | string | `"10s"` | Proxy scrape timeout |
| podMonitor.proxy.metricRelabelings | list | `[]` | `metricRelabelings` of the proxy endpoint, for example to drop high-cardinality series |
| podMonitor.controller.enabled | bool | `true` | Create the PodMonitor for the Envoy Gateway controller |
| podMonitor.controller.interval | string | `"30s"` | Controller scrape interval |
| podMonitor.controller.scrapeTimeout | string | `"10s"` | Controller scrape timeout |
| podMonitor.labels | object | `{}` | Additional labels for both PodMonitors, for example to match the Prometheus `podMonitorSelector` |
| grafanaDashboards.enabled | bool | `true` | Create the three GrafanaDashboard resources |
| grafanaDashboards.labels | object | `{}` | Additional labels for the GrafanaDashboards, for example to match the Grafana `dashboardLabelSelector` |
| prometheusRule.enabled | bool | `true` | Create the PrometheusRule |
| prometheusRule.labels | object | `{}` | Additional labels for the PrometheusRule, for example to match the Prometheus `ruleSelector` |
| prometheusRule.alerts.http4xx.enabled | bool | `true` | Render `EnvoyGatewayHighHttp4xxErrorRate` |
| prometheusRule.alerts.http4xx.threshold | number | `5` | Share of upstream 4xx responses per route, percent |
| prometheusRule.alerts.http4xx.for | string | `"1m"` | Alert `for` duration |
| prometheusRule.alerts.http4xx.severity | string | `"high"` | Alert `severity` label |
| prometheusRule.alerts.http5xx.enabled | bool | `true` | Render `EnvoyGatewayHighHttp5xxErrorRate` |
| prometheusRule.alerts.http5xx.threshold | number | `5` | Share of upstream 5xx responses per route, percent |
| prometheusRule.alerts.http5xx.for | string | `"1m"` | Alert `for` duration |
| prometheusRule.alerts.http5xx.severity | string | `"high"` | Alert `severity` label |
| prometheusRule.alerts.latency.enabled | bool | `true` | Render `EnvoyGatewayLatencyHigh` |
| prometheusRule.alerts.latency.threshold | number | `3000` | p99 upstream request time per route, milliseconds |
| prometheusRule.alerts.latency.for | string | `"2m"` | Alert `for` duration |
| prometheusRule.alerts.latency.severity | string | `"warning"` | Alert `severity` label |
| prometheusRule.alerts.controllerDown.enabled | bool | `true` | Render `EnvoyGatewayControllerDown` |
| prometheusRule.alerts.controllerDown.for | string | `"5m"` | Alert `for` duration |
| prometheusRule.alerts.controllerDown.severity | string | `"high"` | Alert `severity` label |
| prometheusRule.alerts.xdsFailures.enabled | bool | `true` | Render `EnvoyGatewayXdsSnapshotUpdateFailures` |
| prometheusRule.alerts.xdsFailures.for | string | `"5m"` | Alert `for` duration |
| prometheusRule.alerts.xdsFailures.severity | string | `"warning"` | Alert `severity` label |

## Monitoring

The `envoy-gateway-monitoring` chart delivers scrape configuration, Grafana dashboards and alert rules for Envoy Gateway as monitoring-operator custom resources. It creates only `PodMonitor` and `PrometheusRule` (`monitoring.coreos.com/v1`) and `GrafanaDashboard` (`integreatly.org/v1alpha1`) objects, no Prometheus, Grafana or other workloads.

### Monitoring Prerequisites

* `envoy-gateway` and `envoy-gateway-cr` are installed.
* The monitoring-operator CRDs exist in the cluster:

```sh
kubectl get crd podmonitors.monitoring.coreos.com prometheusrules.monitoring.coreos.com grafanadashboards.integreatly.org
```

The chart has no CRD detection: if a CRD is missing, install fails with an error that names the missing kind, and nothing is skipped silently. Envoy Gateway is usually installed before monitoring-operator, so install this chart once monitoring is available.

### Metrics Scraping

Two PodMonitors are created:

* The proxy PodMonitor selects the Envoy proxy pods of every Gateway on our GatewayClasses (`default-internal-gateway`, `default-external-gateway` and any additional Gateway), by the labels `app.kubernetes.io/name: envoy`, `app.kubernetes.io/component: proxy` and `app.kubernetes.io/managed-by: envoy-gateway`. It scrapes port `metrics` at `/stats/prometheus` every 30s. New Gateways are picked up without any chart change.
* The controller PodMonitor selects the Envoy Gateway controller pod by `control-plane: envoy-gateway` and scrapes port `metrics` at `/metrics` every 30s. It sets the fixed label `job="envoy-gateway-controller"`.

Every proxy series gets two extra labels:

* `gateway` — the name of the Gateway that owns the proxy pod (pod label `gateway.envoyproxy.io/owning-gateway-name`), for example `default-external-gateway`.
* `node` — the node where the proxy pod runs.

Both PodMonitors only select pods in `targetNamespace` (the release namespace by default) via `namespaceSelector.matchNames`. Istio sidecars and other Envoy-based components in other namespaces are never scraped, and the dashboards and alerts ignore their series because they have no `gateway` label.

### Dashboards

Three dashboards are delivered, tagged `k8s` and `envoy-gateway`:

| Title | Content |
| ----- | ------- |
| Envoy Gateway / Proxy | Server liveness, memory, downstream and upstream requests, latency, bytes, HTTP status classes, cluster membership, certificate expiry |
| Envoy Gateway / Routes and Upstreams | Per-route (Envoy cluster) requests, latency, status classes, endpoint health, outlier detection, proxy memory against the container limit |
| Envoy Gateway / Controller | Envoy Gateway controller internals: watchable queues, status updates, xDS snapshots, resource apply and delete, Wasm cache |

Variables:

* `datasource` — Prometheus datasource, default `Platform Monitoring Promxy`.
* `cluster` — Kubernetes cluster.
* `namespace` — Envoy Gateway namespace.
* `gateway` (Proxy and Routes and Upstreams only) — one Gateway at a time; there is no "All" option, so the panels always show a single data plane.
* Routes and Upstreams also has the route filters `envoy_cluster`, `route_namespace`, `route` and `rule`. They are named so as not to clash with `cluster` and `namespace`.
* Controller also has `Runner`.

Each dashboard uid is `egw-proxy-<hash>`, `egw-upstreams-<hash>` or `egw-controller-<hash>`, where `<hash>` is the first 16 hex characters of the SHA-256 of the release namespace. The uids are at most 31 characters long for any namespace length, so installations in different namespaces can share one Grafana without overwriting each other's dashboards. For example, the namespace `gateway-system` gives `egw-proxy-6f67fb7193c8824c`.

To find the uids of an installation, compute the hash of its namespace:

```bash
printf '%s' gateway-system | sha256sum | cut -c1-16
```

### Alerts

One PrometheusRule with the group `envoy-gateway.rules` is created. The data-plane alerts are evaluated per route and group by `gateway`, `envoy_cluster_name` (for example `httproute/<namespace>/<name>/rule/<n>`) and `node`. They only consider route clusters of our proxies in `targetNamespace`.

| Alert | Condition | Default threshold | Default `for` | Default severity |
| ----- | --------- | ----------------- | ------------- | ---------------- |
| EnvoyGatewayHighHttp4xxErrorRate | Share of upstream 4xx responses of a route over 2m | 5 % | 1m | high |
| EnvoyGatewayHighHttp5xxErrorRate | Share of upstream 5xx responses of a route over 2m | 5 % | 1m | high |
| EnvoyGatewayLatencyHigh | p99 upstream request time of a route over 2m | 3000 ms | 2m | warning |
| EnvoyGatewayControllerDown | No Envoy Gateway controller target is up, or no target exists | — | 5m | high |
| EnvoyGatewayXdsSnapshotUpdateFailures | The controller reports failed xDS snapshot updates in the last 5m | > 0 | 5m | warning |

Each alert can be disabled and tuned via `prometheusRule.alerts.*` (see [Monitoring Values](#envoy-gateway-monitoring-chart-values)).

Caveats:

* The error-rate alerts use cluster (upstream) statistics, `envoy_cluster_upstream_rq_xx`. Replies that Envoy generates itself never reach a cluster and are not counted, for example the 404 for a request that matches no route. Only the downstream statistics `envoy_http_downstream_rq_xx` count them; they are shown in the Proxy dashboard.
* On low-traffic routes a single error can exceed the percentage threshold.
* For multi-replica or DaemonSet gateways, a route that fails on every node raises one alert per node.
* `EnvoyGatewayControllerDown` also fires when the controller target is absent. If Envoy Gateway is uninstalled while this chart stays installed, the alert fires; this is expected, and the monitoring chart must be uninstalled too.

### Compatibility Contract

The `envoy-gateway-monitoring` chart is tested against the `envoy-gateway` chart with the same version number. There is no enforced version check. The chart relies on the following upstream Envoy Gateway behaviour:

* Proxy pod labels `app.kubernetes.io/name: envoy`, `app.kubernetes.io/component: proxy`, `app.kubernetes.io/managed-by: envoy-gateway`.
* Owning gateway pod label `gateway.envoyproxy.io/owning-gateway-name` (not set when `mergeGateways` is used).
* Controller pod label `control-plane: envoy-gateway`.
* Metrics port `metrics` (19001) and the paths `/stats/prometheus` (proxy) and `/metrics` (controller).
* Envoy Gateway runs in `targetNamespace`.

Control-plane metric names and labels may change between Envoy Gateway versions. After an upgrade this shows up as "No data" panels in the Controller dashboard, and `EnvoyGatewayXdsSnapshotUpdateFailures` silently stops matching. Re-check the controller `/metrics` when bumping Envoy Gateway.

## AWS Application Load Balancer (ALB) Integration

The information for AWS Application Load Balancer (ALB) integration for Envoy API Gateway is provided below.

### Problem Statement

AWS as a public cloud provider has Web Application Firewall (WAF) in its services scope. It could be attached to ALB only. The [aws-load-balancer-controller](https://github.com/kubernetes-sigs/aws-load-balancer-controller) creates ALBonly for `Ingress` resources. This makes it impossible to send the traffic to Envoy Gateway
directly, since it uses only `Services` and aws-load-balancer-controller creates Network Load Balancer (NLB) in that case. To solve this problem, it is necessary to change the type of related `Service` and create `Ingress` that points to Envoy Gateway `Service`. After that measures, NLB gets destroyed and ALB will be created.

### Implementation Steps

The implementation steps are specified below.

1. Set `gatewayClasses.external.envoyService.type` to `ClusterIP` and set `gatewayClasses.external.envoyService.name`, it must be not empty.
2. Set `defaultGateways.external.proxyProtocol` to  `false`.
3. Set the `gatewayClasses.external.ingress.create` option to `true`. The `alb.ingress.kubernetes.io/certificate-arn` annotation enables HTTPS and points to a TLS certificate ARN that could be taken from AWS Certificate Manager, set it. The `gatewayClasses.external.ingress` section should be like the following:

```yaml
    ingress:
      create: true
      name: alb
      annotations:
        kubernetes.io/ingress.class: alb
        alb.ingress.kubernetes.io/load-balancer-name: alb
        alb.ingress.kubernetes.io/scheme: internal
        alb.ingress.kubernetes.io/target-type: ip
        alb.ingress.kubernetes.io/healthcheck-port: '19002'
        alb.ingress.kubernetes.io/healthcheck-path: /healthz
        alb.ingress.kubernetes.io/certificate-arn: arn:aws:acm:us-east-1:xxxxx:certificate/xxxxxxx
```

4. Install the Envoy Gateway.
5. Check the [availability of the HTTPRoute](Troubleshooting.md#httproute)

## Security Hardening

All components ship with hardened security defaults out of the box. The following settings are applied uniformly across the Envoy Gateway controller deployment, the certgen Job, the pre-upgrade Job, and every Envoy proxy container:

| Setting | Value | Scope |
| --------- | ------- | ------- |
| `runAsNonRoot` | `true` | pod & container |
| `allowPrivilegeEscalation` | `false` | container |
| `readOnlyRootFilesystem` | `true` | container |
| `capabilities.drop` | `["ALL"]` | container |
| `seccompProfile.type` | `RuntimeDefault` | pod |

Because `readOnlyRootFilesystem: true` is enforced, every component that needs writable scratch space mounts a dedicated `emptyDir` volume at `/tmp` (size-limited to `100Mi` by default).

The Envoy proxy container security context is configurable via `gatewayClasses.internal.envoyDeployment.securityContext` and `gatewayClasses.external.envoyDeployment.securityContext`. The `/tmp` volume size limit is controlled by the corresponding `tmpSizeLimit` field (default `100Mi`):

```yaml
gatewayClasses:
  internal:
    envoyDeployment:
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop:
            - "ALL"
        readOnlyRootFilesystem: true
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      tmpSizeLimit: 100Mi
```

On Kubernetes (i.e. `PAAS_PLATFORM=KUBERNETES`), the Envoy Gateway controller pod additionally sets `runAsUser: 1000` and `runAsGroup: 1000`.

## Pod Priority

A [PriorityClass](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/) can be assigned to the control plane and data plane pods. By default, no priority class is set and the cluster default priority is used. The referenced PriorityClass must exist in the cluster before installation.

Control plane (Envoy Gateway controller), `envoy-gateway` chart:

```yaml
gateway-helm:
  deployment:
    priorityClassName: system-cluster-critical
```

Data plane (Envoy proxy pods), `envoy-gateway-cr` chart, set separately for each GatewayClass:

```yaml
gatewayClasses:
  internal:
    envoyDeployment:
      priorityClassName: system-cluster-critical
  external:
    envoyDeployment:
      priorityClassName: system-cluster-critical
```

## Upgrade

Basically, upgrade procedure similar to installation, except the one thing. All of the CRDs must be upgraded before the other resources in case of native Helm usage.
