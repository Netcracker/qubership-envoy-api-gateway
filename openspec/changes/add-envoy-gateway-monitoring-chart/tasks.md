# Tasks

## 1. Chart scaffold

- [x] 1.1 Before any edits, render `envoy-gateway` and `envoy-gateway-cr` with `helm template` twice: once with default values, and once with the CLAUDE.md overrides (`defaultGateways.external.tcp/udp/tls`, both `gatewayClasses.*.envoyDeployment.daemonset`, `defaultGateways.external.hostPorts`). Save the output to `/tmp/eg-baseline/` and verify the files are non-empty.
- [x] 1.2 Create `charts/envoy-gateway-monitoring/` with `Chart.yaml` (name `envoy-gateway-monitoring`, `version: 0.0.0-latest`, `appVersion: "latest"`), `.helmignore`, `templates/NOTES.txt` and `templates/_helpers.tpl`. The helpers are `egm.labels` (component `monitoring`, part-of, managed-by), `egm.targetNamespace` (defaults to the release namespace) and `egm.dashboardUid` (`printf "%.40s"`). Verify that `helm lint charts/envoy-gateway-monitoring` passes.
- [x] 1.3 Create `values.yaml` with the D1 layout and `values.schema.json` covering every key: types, `additionalProperties: false` on the alert objects, numeric thresholds, and duration-pattern strings for `interval`, `scrapeTimeout` and `for`. Verify `helm lint` passes, and verify that `--set prometheusRule.alerts.http5xx.threshold=abc` fails schema validation.
- [x] 1.4 Add `**/charts/envoy-gateway-monitoring/templates/**` to `.yamlignore`. Verify that `yamllint -c .github/linters/.yaml-lint.yml charts/envoy-gateway-monitoring` reports no errors.

## 2. Metrics scraping

- [x] 2.1 Implement `templates/podmonitor-proxy.yaml` per design D2: the three upstream proxy labels, `namespaceSelector.matchNames`, the `metrics` endpoint `/stats/prometheus` at 30s/10s, the `gateway` and `node` relabelings, and optional `metricRelabelings`. Verify that `helm template` output has these fields and contains no `any: true`.
- [x] 2.2 Implement `templates/podmonitor-controller.yaml` per design D3: `control-plane: envoy-gateway`, the `metrics` endpoint `/metrics` at 30s, and a relabeling that sets `job=envoy-gateway-controller`. Verify it in the `helm template` output.
- [x] 2.3 Render with `--set targetNamespace=envoy-gw` and with a `metricRelabelings` drop rule, using a values file. Verify that both PodMonitors use `matchNames: [ envoy-gw ]` and that the rule appears under the proxy endpoint.
- [x] 2.4 Check the scrape contract against the pinned upstream: proxy container port `metrics`/19001 and the owning-gateway pod label, from the Envoy Gateway v1.9 infra source or a running proxy pod (`kubectl get pod -o yaml`). Verify that the controller selector matches only the Deployment by grepping `control-plane:` across `charts/envoy-gateway/charts/gateway-helm/templates`. Record the findings in the PR description.
- [x] 2.5 Document scraping in `docs/public/Installation.md` under a new "Monitoring" section: what is scraped, the `gateway` and `node` labels, Istio isolation, `targetNamespace`, `metricRelabelings`, and the prerequisite that Prometheus watches the release namespace and selects PodMonitors (`podMonitor.labels`). Verify that the markdown renders and the section links resolve.

## 3. Dashboards

- [x] 3.1 Fetch the upstream v1.9.3 files `envoy-proxy-global.json`, `envoy-clusters.json` and `envoy-gateway-global.json` from `charts/gateway-addons-helm/dashboards/` into a temporary directory. Verify the three files parse as JSON.
- [x] 3.2 Write `scripts/monitoring/rewrite-dashboards.py` per design D5. It sets the titles, the uid placeholder and the tags, and replaces the variables `datasource`, `cluster`, `namespace` and `gateway` (single-select, no All). It renames the upstreams variables `cluster`, `namespace` and `resource` to `envoy_cluster`, `route_namespace` and `route`. It injects the matchers into every `envoy_*` reference and rewrites `kube_pod_container_resource_limits` to the pod join. Run it to produce `charts/envoy-gateway-monitoring/dashboards/{proxy,upstreams,controller}.json`, and verify the outputs parse as JSON.
- [x] 3.3 Write `scripts/monitoring/verify-dashboards.py` with the D5 checks. Verify that it exits 0 on the generated dashboards, and exits non-zero when a matcher is removed from one query in a scratch copy.
- [x] 3.4 Review the generated JSON by hand against upstream (`diff` of pretty-printed JSON). Check that latency panels based on `*_time_bucket` use the milliseconds unit and fix any that don't. Check that no `$Namespace` remains. Verify that `verify-dashboards.py` still passes after any manual edits.
- [x] 3.5 Implement `templates/grafanadashboards.yaml`: three `integreatly.org/v1alpha1` GrafanaDashboard objects, `.Files.Get` plus `replace "__DASHBOARD_UID__"`, the common labels plus `grafanaDashboards.labels`, gated by `grafanaDashboards.enabled`. Verify with `helm template` that the uids are `<ns>-envoy-gateway-{proxy,upstreams,controller}`, and that a 40-character namespace yields uids truncated to 40.
- [x] 3.6 If a Grafana instance is reachable, import the rendered dashboards and verify that the variables populate and the panels show data for each default gateway. Otherwise, record this as a manual check for the PR reviewer.
- [x] 3.7 Document the dashboards in the Monitoring section: titles, variables, single-gateway selection and the uid scheme for shared Grafana. Verify the section is present.

## 4. Alerts

- [x] 4.1 Confirm the controller metric `xds_snapshot_update_total` and its `status` label values for Envoy Gateway v1.9, from the upstream source (`internal/xds/server` metrics) or a live controller `/metrics`. Update design D6 if the failure value or metric differs, and verify the chosen selector matches a real series name.
- [x] 4.2 Implement `templates/prometheusrule.yaml` per design D6: the five alerts with expressions, `for`, `severity`, `summary` and `description`. Each alert is gated by its own `enabled`, the whole rule by `prometheusRule.enabled`, and the rule carries the common labels plus `prometheusRule.labels`. Verify with `helm template` that every expression has `namespace="<targetNamespace>"`, and that the data-plane rules have `gateway!=""` and group by `gateway, envoy_cluster_name, node`.
- [x] 4.3 Validate the rendered rules with `promtool check rules` (extract `spec` from the `helm template` output). If `promtool` is unavailable, use a `prom/prometheus` container. Verify there are no errors.
- [x] 4.4 Render with the thresholds overridden (`http5xx.threshold=10`, `http5xx.for=5m`) and with `latency.enabled=false`. Verify the expression compares against 10, `for: 5m` is set, and `EnvoyGatewayLatencyHigh` is absent.
- [x] 4.5 Document the alerts in the Monitoring section: the alert table with defaults, the upstream-versus-downstream caveat (Envoy-generated replies such as an unmatched-route 404 appear only in `envoy_http_downstream_rq_xx`), and the `EnvoyGatewayControllerDown` behaviour when Envoy Gateway is removed but this chart remains. Verify the section is present.

## 5. Release, repo docs and contract

- [x] 5.1 Add the `qubership-envoy-gateway-monitoring` entry to `.qubership/helm-charts-release-config.yaml` (chart file, values file, transfer image line). Verify that the YAML lints and the paths exist.
- [x] 5.2 Update `CLAUDE.md`: describe three charts, add the install order (`envoy-gateway`, then `envoy-gateway-cr`, then `envoy-gateway-monitoring` once the monitoring CRDs exist), add the "fails loudly without CRDs" note, and add the monitoring `helm template` test step (default values, and overrides of `targetNamespace`, thresholds and `metricRelabelings`). Verify the file reads consistently.
- [x] 5.3 Update `README.md` and the "Charts Structure" and "Installation via Helm" parts of `docs/public/Installation.md` for the third chart. Add the prerequisites (monitoring-operator CRDs and a Prometheus that selects the release namespace), the full values table for `envoy-gateway-monitoring`, and the compatibility contract (same-numbered `envoy-gateway`, the upstream labels, port and paths it depends on, and possible "No data" after control-plane metric renames). Verify that every `values.yaml` key appears in the table.

## 6. Integration checks

- [x] 6.1 Run `helm template` for `envoy-gateway-monitoring` with default values, and again with a values file that overrides `targetNamespace`, the thresholds and `metricRelabelings`. Verify that only PodMonitor, PrometheusRule and GrafanaDashboard objects are rendered, each with `app.kubernetes.io/component: monitoring`, `part-of` and `managed-by`.
- [x] 6.2 Re-render `envoy-gateway` and `envoy-gateway-cr` with the same two value sets as task 1.1. Verify that `diff -r` against `/tmp/eg-baseline/` is empty.
- [x] 6.3 Run `helm lint charts/envoy-gateway-monitoring`, `yamllint -c .github/linters/.yaml-lint.yml charts/envoy-gateway-monitoring .qubership/helm-charts-release-config.yaml`, and `scripts/monitoring/verify-dashboards.py`. Verify that all exit 0.
- [x] 6.4 Run `openspec validate add-envoy-gateway-monitoring-chart --strict` and verify that it passes.
- [x] 6.5 If a test cluster is available, install into a cluster without the monitoring CRDs and verify that the release fails and names the missing kind. Then install with the CRDs and verify that the Prometheus targets for proxies and controller are up. Otherwise, list both checks as manual verification in the PR.