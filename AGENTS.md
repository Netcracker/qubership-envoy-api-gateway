# AGENTS.md

Helm chart distribution for **Envoy Gateway** on Kubernetes 1.29+.
There is no application source code, REST API, or database in this repository.
Install order, values reference, and cluster checks:
[docs/public/Installation.md](docs/public/Installation.md),
[docs/public/Troubleshooting.md](docs/public/Troubleshooting.md).

## Repository layout

| Path | Contents |
|------|----------|
| `charts/envoy-gateway/` | Controller chart. Wraps vendored `charts/gateway-helm` (pinned in `Chart.yaml`). |
| `charts/envoy-gateway-cr/` | Custom resources: `GatewayClass`, `Gateway`, `EnvoyProxy`, traffic policies. Primary config in `values.yaml`. |
| `charts/*/resource-profiles/` | CPU/memory presets (`dev`, `small`, `medium`, `large`, `prod`). |
| `charts/*/values.schema.json` | JSON Schema for that chart’s `values.yaml` (hand-maintained). |
| `docs/public/` | User docs (installation values tables, troubleshooting). |
| `docker-transfer/` | Scratch image that ships packaged charts. |
| `agent-packages/` | APM troubleshooting skill; one reference file is synced from docs. |
| `.github/` | CI (super-linter, push/release, skill sync). |
| `.qubership/` | Release and Docker build config. |

No `tests/`, Makefile, or unit-test suite exists. Chart correctness is checked with `helm template` and `yamllint`.

## Backward-compatibility rules

Helm `values.yaml` keys and defaults are the public contract for both charts.

- **Allowed without asking:** add a new optional key with a default that preserves current rendered manifests when the key is omitted; extend lists/maps; tighten docs/schema to match existing behaviour.
- **Stop and ask a human before:** renaming, removing, or changing the type/default of an existing values key; changing `config.envoyGateway.gateway.controllerName`; changing default Gateway / GatewayClass / EnvoyProxy resource names; altering install order (`envoy-gateway` before `envoy-gateway-cr`); bumping the vendored `gateway-helm` / image tags in `global.images`; editing anything under `charts/envoy-gateway/charts/gateway-helm/`.
- **Upstream CRDs** under `charts/envoy-gateway/charts/gateway-helm/charts/crds/` are the Gateway API / Envoy Gateway CRD contract. Do not patch them in this repo. A CRD or controller bump is an explicit human-approved dependency upgrade, not a local edit.
- This repo has **no** first-party REST API or DB migrations. Do not invent compatibility rules for those.

## Prohibited actions

- Do not edit files under `charts/envoy-gateway/charts/gateway-helm/` (including `charts/crds/**`). Replace that tree only as part of an approved upstream chart upgrade.
- Do not edit `agent-packages/troubleshoot-envoy-api-gateway/.apm/skills/troubleshoot-envoy-api-gateway/references/Troubleshooting.md` by hand. Edit `docs/public/Troubleshooting.md` only (see Generated / synced files).
- Do not delete or empty `charts/*/values.schema.json`.
- Do not change `.github/workflows/*` release/push image tags or secrets wiring unless the task is explicitly about CI.
- Do not run `helm install` / `helm upgrade` against a real cluster, or `docker push`, unless the user explicitly asks.
- Do not commit credentials, kubeconfigs, or private keys into values samples or docs.

## Generated / synced files

| File | Rule | How to refresh |
|------|------|----------------|
| `charts/envoy-gateway/charts/gateway-helm/**` | Vendored upstream. Never hand-edit. | Human-approved copy of a new upstream `gateway-helm` release into `charts/envoy-gateway/charts/gateway-helm/`, then align `charts/envoy-gateway/Chart.yaml` dependency version. |
| `agent-packages/.../references/Troubleshooting.md` | Synced copy. Never hand-edit. | After changing `docs/public/Troubleshooting.md`, run: `cp docs/public/Troubleshooting.md agent-packages/troubleshoot-envoy-api-gateway/.apm/skills/troubleshoot-envoy-api-gateway/references/Troubleshooting.md` (CI also syncs on push to `main` via `.github/workflows/sync-troubleshooting-skill.yaml`). |

`charts/*/values.schema.json` are **not** codegen output. Update them by hand whenever the matching `values.yaml` changes (add/remove/rename keys or change types/defaults).

## How to test changes

### Lint (after any YAML under `charts/` or `.github/`)

```bash
yamllint -c .github/linters/.yaml-lint.yml charts/
```

**Pass:** exit code 0. Indentation is 2 spaces; spaces inside `{ }` required per `.github/linters/.yaml-lint.yml`.

### Helm render — defaults (after any change under `charts/`)

```bash
helm template test-eg charts/envoy-gateway -n gateway-system >/tmp/eg-default.yaml
helm template test-eg-cr charts/envoy-gateway-cr -n gateway-system >/tmp/eg-cr-default.yaml
```

**Pass:** both commands exit 0; output is non-empty YAML.

### Helm render — non-default gates (after changes to `envoy-gateway-cr` templates or the listed values)

Create `/tmp/eg-cr-gates.yaml`:

```yaml
gatewayClasses:
  internal:
    envoyDeployment:
      daemonset: true
  external:
    envoyDeployment:
      daemonset: true
defaultGateways:
  external:
    hostPorts: true
    tcp:
      - name: sftp
        namespaceLabel: All
        port: 2222
    udp:
      - name: tftp
        namespaceLabel: All
        port: 6969
    tls:
      - name: tls-1
        port: 4443
        hostname: example.cluster.local
        namespaceLabel: All
```

```bash
helm template test-eg-cr charts/envoy-gateway-cr -n gateway-system -f /tmp/eg-cr-gates.yaml >/tmp/eg-cr-gates-out.yaml
```

**Pass:** exit 0; rendered manifests contain DaemonSet (not only Deployment) for the proxy when `daemonset: true`; TCP/UDP/TLS listeners and hostPort-related settings appear when those values are set.

### Docs and schema (after `charts/*/values.yaml` changes)

1. Update the matching keys in `charts/envoy-gateway/values.schema.json` or `charts/envoy-gateway-cr/values.schema.json`.
2. Update the values tables in [docs/public/Installation.md](docs/public/Installation.md) for every added, removed, renamed, or re-defaulted key.
3. If troubleshooting behaviour changed, edit `docs/public/Troubleshooting.md` and refresh the synced copy (command above).

**Pass:** every key in each `values.yaml` exists in that chart’s `values.schema.json` with the correct type; Installation.md tables mention new/changed keys; no stale keys left only in schema or docs.

### Definition of done

A change is ready when all of the following hold:

1. `yamllint` on `charts/` exits 0.
2. Default `helm template` for both charts exits 0.
3. If `envoy-gateway-cr` templates or the gate fields above were touched, the non-default `helm template` exits 0 and shows the expected objects.
4. Any `values.yaml` edit has matching `values.schema.json` + Installation.md updates in the same change.
5. No files under `charts/envoy-gateway/charts/gateway-helm/` were modified unless the task is an approved upstream bump.
6. The synced Troubleshooting reference matches `docs/public/Troubleshooting.md` when that doc changed.
