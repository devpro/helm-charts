{{/*
Expand the name of the chart.
*/}}
{{- define "liveship.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
Truncated to 63 chars because some Kubernetes name fields have this limit.
*/}}
{{- define "liveship.fullname" -}}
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

{{/*
Create chart label value (name + version).
*/}}
{{- define "liveship.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels applied to all resources.
*/}}
{{- define "liveship.labels" -}}
helm.sh/chart: {{ include "liveship.chart" . }}
{{ include "liveship.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels (used by Service and Deployment).
*/}}
{{- define "liveship.selectorLabels" -}}
app.kubernetes.io/name: {{ include "liveship.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
ServiceAccount name.
*/}}
{{- define "liveship.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "liveship.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Name of the auth Secret (NEXTAUTH_SECRET / ENCRYPTION_KEY keys).
*/}}
{{- define "liveship.authSecretName" -}}
{{- if .Values.auth.existingSecret }}
{{- .Values.auth.existingSecret }}
{{- else }}
{{- printf "%s-auth" (include "liveship.fullname" .) }}
{{- end }}
{{- end }}

{{/*
Name of the MongoDB connection Secret (MONGODB_URI key).
*/}}
{{- define "liveship.mongoSecretName" -}}
{{- if .Values.database.mongodb.existingSecret }}
{{- .Values.database.mongodb.existingSecret }}
{{- else }}
{{- printf "%s-mongo" (include "liveship.fullname" .) }}
{{- end }}
{{- end }}

{{/*
External URL of the app (NEXTAUTH_URL). auth.url wins; otherwise derived from
the ingress host and TLS setting; otherwise localhost:3000, which matches the
kubectl port-forward instructions in NOTES.txt (NextAuth builds every
login/callback redirect from this value, so it has to be what the browser uses).
*/}}
{{- define "liveship.nextauthUrl" -}}
{{- if .Values.auth.url -}}
{{- .Values.auth.url -}}
{{- else if and .Values.ingress.enabled .Values.ingress.host -}}
{{- printf "http%s://%s" (ternary "s" "" .Values.ingress.tls.enabled) .Values.ingress.host -}}
{{- else -}}
http://localhost:3000
{{- end -}}
{{- end }}

{{/*
Full name of the bundled mongodb subchart, as its common.names.fullname computes it with the alias "mongodb".
*/}}
{{- define "liveship.mongodbFullname" -}}
{{- if .Values.mongodb.fullnameOverride -}}
{{- .Values.mongodb.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default "mongodb" .Values.mongodb.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end }}

{{/*
MONGODB_URI: database.mongodb.uri wins, then the bundled subchart.
The bundled replica set is reached through each member's name in its headless Service, the names its replica set configuration holds, with the replica set name the driver checks.
The database is selected by MONGODB_DB (database.mongodb.dbName), not the URI path.
*/}}
{{- define "liveship.mongoUri" -}}
{{- if .Values.database.mongodb.uri -}}
{{- .Values.database.mongodb.uri -}}
{{- else if .Values.mongodb.enabled -}}
{{- $fullname := include "liveship.mongodbFullname" . -}}
{{- $hosts := list -}}
{{- range $i := until (int (default 1 .Values.mongodb.replicaCount)) -}}
{{- $hosts = append $hosts (printf "%s-%d.%s-headless.%s.svc:27017" $fullname $i $fullname $.Release.Namespace) -}}
{{- end -}}
{{- printf "mongodb://%s:%s@%s/?replicaSet=%s&authSource=admin" (default "root" .Values.mongodb.auth.rootUser) .Values.mongodb.auth.rootPassword (join "," $hosts) (default "rs0" .Values.mongodb.replicaSetName) -}}
{{- end -}}
{{- end }}

{{/*
true when DB_TYPE is sqlite.
*/}}
{{- define "liveship.sqlite" -}}
{{- if eq .Values.database.type "sqlite" }}true{{ end -}}
{{- end }}

{{/*
true when MONGODB_URI is set: from database.mongodb.uri, database.mongodb.existingSecret or the bundled mongodb chart, whatever DB_TYPE is.
*/}}
{{- define "liveship.mongodb" -}}
{{- if or .Values.database.mongodb.uri .Values.database.mongodb.existingSecret .Values.mongodb.enabled }}true{{ end -}}
{{- end }}

{{/*
Pod security context: on SQLite, fsGroup 1001 makes the volume writable by the image user, unless podSecurityContext sets its own.
*/}}
{{- define "liveship.podSecurityContext" -}}
{{- $context := deepCopy .Values.podSecurityContext -}}
{{- if and (include "liveship.sqlite" .) (not (hasKey $context "fsGroup")) -}}
{{- $_ := set $context "fsGroup" 1001 -}}
{{- end -}}
{{- if $context -}}
{{- toYaml $context -}}
{{- end -}}
{{- end }}

{{/*
Environment of every Liveship container, server and worker alike.
*/}}
{{- define "liveship.envFrom" -}}
- configMapRef:
    name: {{ include "liveship.fullname" . }}-config
# The Secrets' keys match the app's env var names exactly (envFrom has no per-key rename).
- secretRef:
    name: {{ include "liveship.authSecretName" . }}
{{- if include "liveship.mongodb" . }}
- secretRef:
    name: {{ include "liveship.mongoSecretName" . }}
{{- end }}
{{- end }}

{{- define "liveship.env" -}}
- name: DB_TYPE
  value: {{ .Values.database.type | quote }}
{{- if include "liveship.sqlite" . }}
- name: SQLITE_PATH
  value: {{ .Values.database.sqlite.path | quote }}
{{- end }}
{{- with .Values.extraEnv }}
{{ toYaml . }}
{{- end }}
{{- end }}

{{/*
Environment of the worker, on top of liveship.env.
*/}}
{{- define "liveship.workerEnv" -}}
- name: LINEAGE_INTERVAL_MINUTES
  value: {{ .Values.worker.lineageIntervalMinutes | quote }}
- name: DISCOVERY_REFRESH_MINUTES
  value: {{ .Values.worker.discoveryRefreshMinutes | quote }}
{{- end }}

{{/*
Labels of the worker Pods: another name than the server's, so that neither the server Deployment, its Service nor its PodDisruptionBudget selects them.
*/}}
{{- define "liveship.workerSelectorLabels" -}}
app.kubernetes.io/name: {{ include "liveship.name" . }}-worker
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: worker
{{- end }}

{{/*
Annotations of an object running the worker, which serves no endpoint a probe could check: a probe that always passes would only hide that.
*/}}
{{- define "liveship.workerLinterAnnotations" -}}
ignore-check.kube-linter.io/no-liveness-probe: "The worker serves no endpoint a probe could check."
ignore-check.kube-linter.io/no-readiness-probe: "The worker serves no endpoint a probe could check."
{{- end }}

{{- define "liveship.workerLabels" -}}
helm.sh/chart: {{ include "liveship.chart" . }}
{{ include "liveship.workerSelectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
NextAuth secret — auth.nextauthSecret wins; otherwise reused from the existing Secret on upgrade (via lookup), or freshly generated on first install.
`lookup` returns nothing outside a real cluster (e.g. `helm template`), so offline rendering always generates a fresh value —
expected, and harmless for a dry render.
Only called from secret.yaml when auth.existingSecret is not set.
*/}}
{{- define "liveship.nextauthSecret" -}}
{{- if .Values.auth.nextauthSecret -}}
{{- .Values.auth.nextauthSecret -}}
{{- else -}}
{{- $existing := lookup "v1" "Secret" .Release.Namespace (include "liveship.authSecretName" .) -}}
{{- if and $existing $existing.data (hasKey $existing.data "NEXTAUTH_SECRET") -}}
{{- index $existing.data "NEXTAUTH_SECRET" | b64dec -}}
{{- else -}}
{{- randAlphaNum 48 -}}
{{- end -}}
{{- end -}}
{{- end }}

{{/*
Encryption key — same reuse-then-generate pattern as liveship.nextauthSecret above,
except the generated value must be exactly 64 hex characters (the app enforces
a 32-byte hex key): sha256sum of a random string gives exactly that.
Only called from secret.yaml when auth.existingSecret is not set.
*/}}
{{- define "liveship.encryptionKey" -}}
{{- if .Values.auth.encryptionKey -}}
{{- .Values.auth.encryptionKey -}}
{{- else -}}
{{- $existing := lookup "v1" "Secret" .Release.Namespace (include "liveship.authSecretName" .) -}}
{{- if and $existing $existing.data (hasKey $existing.data "ENCRYPTION_KEY") -}}
{{- index $existing.data "ENCRYPTION_KEY" | b64dec -}}
{{- else -}}
{{- randAlphaNum 64 | sha256sum -}}
{{- end -}}
{{- end -}}
{{- end }}

{{/*
Validate required values and emit a clear error message.
*/}}
{{- define "liveship.validateValues" -}}
{{- if not .Values.image.repository }}
{{- fail "image.repository is required." }}
{{- end }}
{{- if not .Values.image.tag }}
{{- fail "image.tag is required: the Liveship image is private, so the chart has no default tag." }}
{{- end }}
{{- $type := .Values.database.type }}
{{- if not (has $type (list "mongodb" "sqlite")) }}
{{- fail (printf "database.type (DB_TYPE) must be \"mongodb\" or \"sqlite\", not \"%v\"." $type) }}
{{- end }}
{{- if and (eq $type "mongodb") (not (include "liveship.mongodb" .)) }}
{{- fail "database.type=mongodb needs MONGODB_URI: set database.mongodb.uri, database.mongodb.existingSecret or mongodb.enabled=true." }}
{{- end }}
{{- if and .Values.mongodb.enabled (not .Values.database.mongodb.uri) (not .Values.database.mongodb.existingSecret) }}
{{- if not .Values.mongodb.auth.rootPassword }}
{{- fail "mongodb.auth.rootPassword is required when mongodb.enabled=true (unless database.mongodb.uri or database.mongodb.existingSecret is set instead)." }}
{{- end }}
{{- if ne .Values.mongodb.architecture "replicaset" }}
{{- fail "mongodb.architecture must be replicaset: Liveship uses transactions, which a standalone MongoDB refuses." }}
{{- end }}
{{- end }}
{{- if eq $type "sqlite" }}
{{- if not (hasPrefix "/" .Values.database.sqlite.path) }}
{{- fail "database.sqlite.path (SQLITE_PATH) must be an absolute path: its folder is where the volume is mounted." }}
{{- end }}
{{- if gt (int .Values.replicaCount) 1 }}
{{- fail "database.type=sqlite runs one server Pod, as two Pods must never open the database file at once: set replicaCount=1." }}
{{- end }}
{{- if .Values.autoscaling.enabled }}
{{- fail "database.type=sqlite runs one server Pod, as two Pods must never open the database file at once: set autoscaling.enabled=false." }}
{{- end }}
{{- if and .Values.podDisruptionBudget.enabled (not (has (toString .Values.podDisruptionBudget.minAvailable) (list "0" "0%"))) }}
{{- fail "database.type=sqlite runs one server Pod, which a PodDisruptionBudget keeping a Pod would never let a node drain evict: set podDisruptionBudget.enabled=false." }}
{{- end }}
{{- if .Values.worker.cronJob.enabled }}
{{- fail "worker.cronJob.enabled needs database.type=mongodb: on sqlite the worker runs beside the server, on the same volume." }}
{{- end }}
{{- end }}
{{- if and .Values.ingress.enabled (not .Values.ingress.host) }}
{{- fail "ingress.host is required when ingress.enabled=true." }}
{{- end }}
{{- if and .Values.auth.encryptionKey (not (regexMatch "^[0-9a-fA-F]{64}$" .Values.auth.encryptionKey)) }}
{{- fail "auth.encryptionKey must be exactly 64 hex characters (openssl rand -hex 32) — the app refuses any other shape at startup." }}
{{- end }}
{{- end }}

