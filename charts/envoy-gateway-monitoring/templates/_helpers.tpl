{{/*
Common labels
*/}}
{{- define "egm.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ cat (coalesce .Values.SERVICE_NAME "envoy-gateway") "-" .Release.Namespace | nospace | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/component: monitoring
app.kubernetes.io/part-of: {{ .Values.APPLICATION_NAME }}
app.kubernetes.io/managed-by: {{ .Values.MANAGED_BY }}
{{- end }}

{{/*
Common labels merged with extra labels; common labels win on conflict.
Usage: include "egm.metadataLabels" (dict "root" $ "extra" .Values.podMonitor.labels)
*/}}
{{- define "egm.metadataLabels" -}}
{{- $common := include "egm.labels" .root | fromYaml }}
{{- toYaml (merge $common (.extra | default dict)) }}
{{- end }}

{{/*
Namespace where Envoy Gateway runs; defaults to the release namespace
*/}}
{{- define "egm.targetNamespace" -}}
{{- default .Release.Namespace .Values.targetNamespace }}
{{- end }}

{{/*
Grafana dashboard uid: "<release namespace>-<base>", at most 40 characters.
Usage: include "egm.dashboardUid" (dict "root" $ "base" "envoy-gateway-proxy")
*/}}
{{- define "egm.dashboardUid" -}}
{{- printf "%.40s" (printf "%s-%s" .root.Release.Namespace .base) }}
{{- end }}
