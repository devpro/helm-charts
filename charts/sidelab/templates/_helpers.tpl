{{- define "sidelab.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
truncates the full name to 63 characters, because some Kubernetes name fields have this limit
*/}}
{{- define "sidelab.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{- define "sidelab.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "sidelab.labels" -}}
helm.sh/chart: {{ include "sidelab.chart" . }}
{{ include "sidelab.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "sidelab.selectorLabels" -}}
app.kubernetes.io/name: {{ include "sidelab.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "sidelab.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "sidelab.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
names the auth Secret, which holds the keys JWT_SECRET, ADMIN_USERNAME and ADMIN_PASSWORD
*/}}
{{- define "sidelab.authSecretName" -}}
{{- if .Values.auth.existingSecret }}
{{- .Values.auth.existingSecret }}
{{- else }}
{{- printf "%s-auth" (include "sidelab.fullname" .) }}
{{- end }}
{{- end }}

{{/*
names the MongoDB connection Secret, which holds the key DB_URL
*/}}
{{- define "sidelab.mongoSecretName" -}}
{{- if .Values.database.mongo.existingSecret }}
{{- .Values.database.mongo.existingSecret }}
{{- else }}
{{- printf "%s-mongo" (include "sidelab.fullname" .) }}
{{- end }}
{{- end }}

{{/*
names the ConfigMap with the Ingress template of lab sessions
*/}}
{{- define "sidelab.ingressTemplateConfigMap" -}}
{{- if .Values.launcher.ingressTemplateConfigMap }}
{{- .Values.launcher.ingressTemplateConfigMap }}
{{- else }}
{{- printf "%s-ingress-template" (include "sidelab.fullname" .) }}
{{- end }}
{{- end }}

{{- define "sidelab.imageTag" -}}
{{- .Values.image.tag }}
{{- end }}

{{/*
returns ingress.host, else "sidelab.<domain>" from the top-level `domain` value, else nothing
*/}}
{{- define "sidelab.ingressHost" -}}
{{- if .Values.ingress.host -}}
{{- .Values.ingress.host -}}
{{- else if .Values.domain -}}
{{- printf "sidelab.%s" .Values.domain -}}
{{- end -}}
{{- end }}

{{/*
returns launcher.publicUrl, else the address built from the dashboard Ingress host, https when ingress.tls.enabled.
It returns nothing without either, because the chart knows no address of a NodePort dashboard.
*/}}
{{- define "sidelab.publicUrl" -}}
{{- if .Values.launcher.publicUrl -}}
{{- .Values.launcher.publicUrl -}}
{{- else if and .Values.ingress.enabled (include "sidelab.ingressHost" .) -}}
{{- printf "%s://%s" (ternary "https" "http" .Values.ingress.tls.enabled) (include "sidelab.ingressHost" .) -}}
{{- end -}}
{{- end }}

{{/*
returns launcher.labDomain, else "labs.<domain>" from the top-level `domain` value, else nothing
*/}}
{{- define "sidelab.labDomain" -}}
{{- if .Values.launcher.labDomain -}}
{{- .Values.launcher.labDomain -}}
{{- else if .Values.domain -}}
{{- printf "labs.%s" .Values.domain -}}
{{- end -}}
{{- end }}

{{/*
returns database.mongo.url, else the address of the bundled mongodb subchart,
built from its standalone Service name "<release-name>-mongodb" and mongodb.auth.rootPassword.
secret.yaml calls it only when database.mongo.existingSecret is not set.
*/}}
{{- define "sidelab.mongoUrl" -}}
{{- if .Values.database.mongo.url -}}
{{- .Values.database.mongo.url -}}
{{- else if .Values.mongodb.enabled -}}
{{- printf "mongodb://root:%s@%s-mongodb:27017/sidelab?authSource=admin" .Values.mongodb.auth.rootPassword .Release.Name -}}
{{- end -}}
{{- end }}

{{/*
returns auth.jwtSecret, else the value of the existing Secret, else a new one on first install.
`lookup` returns nothing outside a cluster, so `helm template` generates a new value each time.
secret.yaml calls it only when auth.existingSecret is not set.
*/}}
{{- define "sidelab.jwtSecret" -}}
{{- if .Values.auth.jwtSecret -}}
{{- .Values.auth.jwtSecret -}}
{{- else -}}
{{- $existing := lookup "v1" "Secret" .Release.Namespace (include "sidelab.authSecretName" .) -}}
{{- if and $existing $existing.data (hasKey $existing.data "JWT_SECRET") -}}
{{- index $existing.data "JWT_SECRET" | b64dec -}}
{{- else -}}
{{- randAlphaNum 48 -}}
{{- end -}}
{{- end -}}
{{- end }}

{{/*
returns auth.adminPassword, else the value of the existing Secret, else a new one, as sidelab.jwtSecret does.
secret.yaml calls it only when auth.existingSecret is not set.
*/}}
{{- define "sidelab.adminPassword" -}}
{{- if .Values.auth.adminPassword -}}
{{- .Values.auth.adminPassword -}}
{{- else -}}
{{- $existing := lookup "v1" "Secret" .Release.Namespace (include "sidelab.authSecretName" .) -}}
{{- if and $existing $existing.data (hasKey $existing.data "ADMIN_PASSWORD") -}}
{{- index $existing.data "ADMIN_PASSWORD" | b64dec -}}
{{- else -}}
{{- randAlphaNum 20 -}}
{{- end -}}
{{- end -}}
{{- end }}

{{/*
returns "true" when only one launcher Pod may own the state: a sqlite database, or a volume that is not ReadWriteMany.
It returns "" otherwise, which is false in an `if`.
The Deployment update strategy and the replica validation below both depend on it.
*/}}
{{- define "sidelab.singleWriter" -}}
{{- if eq .Values.database.backend "sqlite" -}}
true
{{- else if and .Values.persistence.enabled (ne .Values.persistence.accessMode "ReadWriteMany") -}}
true
{{- end -}}
{{- end }}

{{/*
returns the highest number of Pods this release can run, autoscaling included
*/}}
{{- define "sidelab.maxReplicas" -}}
{{- if .Values.autoscaling.enabled -}}
{{- max (.Values.replicaCount | int) (.Values.autoscaling.maxReplicas | int) -}}
{{- else -}}
{{- .Values.replicaCount | int -}}
{{- end -}}
{{- end }}

{{/*
fails the render with a clear message, instead of letting a Pod fail at start
*/}}
{{- define "sidelab.validateValues" -}}
{{- if not .Values.image.repository }}
{{- fail "image.repository is required." }}
{{- end }}
{{- if not .Values.image.tag }}
{{- fail "image.tag is required." }}
{{- end }}
{{- if not .Values.launcher.labImage }}
{{- fail "launcher.labImage is required." }}
{{- end }}
{{- if and (eq .Values.database.backend "mongo") (not .Values.database.mongo.url) (not .Values.database.mongo.existingSecret) (not .Values.mongodb.enabled) }}
{{- fail "database.backend=mongo needs one of: database.mongo.url, database.mongo.existingSecret, or mongodb.enabled=true." }}
{{- end }}
{{- if and .Values.mongodb.enabled (not .Values.database.mongo.url) (not .Values.database.mongo.existingSecret) (not .Values.mongodb.auth.rootPassword) }}
{{- fail "mongodb.auth.rootPassword is required when mongodb.enabled=true (unless database.mongo.url or database.mongo.existingSecret is set instead)." }}
{{- end }}
{{- if and .Values.ingress.enabled (not (include "sidelab.ingressHost" .)) }}
{{- fail "ingress.host or domain is required when ingress.enabled=true." }}
{{- end }}
{{- if and (eq .Values.launcher.labAccess "ingress") (not (include "sidelab.labDomain" .)) }}
{{- fail "launcher.labDomain or domain is required when launcher.labAccess=ingress." }}
{{- end }}
{{- if .Values.oidc.issuer }}
{{- if not .Values.oidc.clientId }}
{{- fail "oidc.clientId is required when oidc.issuer is set." }}
{{- end }}
{{- if and (not .Values.auth.existingSecret) (not .Values.oidc.clientSecret) }}
{{- fail "oidc.clientSecret is required when oidc.issuer is set, unless auth.existingSecret holds OIDC_CLIENT_SECRET." }}
{{- end }}
{{- if not (include "sidelab.publicUrl" .) }}
{{- fail "launcher.publicUrl, or the dashboard Ingress, is required when oidc.issuer is set: the redirect URI is built from it." }}
{{- end }}
{{- end }}
{{- if gt (int (include "sidelab.maxReplicas" .)) 1 }}
{{- if eq .Values.database.backend "sqlite" }}
{{- fail "database.backend=sqlite is a single local file and cannot be shared between launcher Pods. More than one replica requires database.backend=mongo and persistence.enabled=false." }}
{{- end }}
{{- if and .Values.persistence.enabled (ne .Values.persistence.accessMode "ReadWriteMany") }}
{{- fail "persistence.accessMode=ReadWriteOnce pins the launcher to a single Pod. More than one replica requires persistence.enabled=false." }}
{{- end }}
{{- end }}
{{- end }}
