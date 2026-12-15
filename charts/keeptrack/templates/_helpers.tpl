{{/*
adds the recommended Kubernetes labels (https://helm.sh/docs/chart_best_practices/labels/) to the `app` and `app.kubernetes.io/name` labels of every template.
They must never go into the spec.selector.matchLabels of a Deployment, which is immutable, so `helm upgrade` would fail on existing releases.
It takes a dict: (dict "app" . "root" $), where "." is the current blazorapp or webapi entry.
*/}}
{{- define "keeptrack.commonLabels" -}}
helm.sh/chart: {{ printf "%s-%s" .root.Chart.Name .root.Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/version: {{ .root.Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .root.Release.Service }}
app.kubernetes.io/instance: {{ .root.Release.Name }}
app.kubernetes.io/part-of: keeptrack
{{- if .app.role }}
app.kubernetes.io/component: {{ .app.role }}
{{- end }}
{{- end -}}
