
{{/*
Reads the key of the CRM Data API from the Secret the values name, or from the one the chart creates.
*/}}
{{- define "salesportal.apiKeyEnv" -}}
valueFrom:
  secretKeyRef:
  {{- if .Values.data.apiKeySecretKeyRef }}
    name: {{ .Values.data.apiKeySecretKeyRef.name }}
    key: {{ .Values.data.apiKeySecretKeyRef.key }}
  {{- else }}
    name: {{ .Release.Name }}-crm-data-api-key
    key: apiKey
  {{- end }}
{{- end }}

{{/*
silences the Secret check of kube-linter on the two APIs only, because they read their settings from environment variables and not from mounted files
*/}}
{{- define "salesportal.apiKeyLinterAnnotations" -}}
ignore-check.kube-linter.io/read-secret-from-env-var: "The application reads its settings from environment variables."
{{- end }}
