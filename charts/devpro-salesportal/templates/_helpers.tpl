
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
