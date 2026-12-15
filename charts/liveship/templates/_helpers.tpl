{{- define "liveship.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
truncates the full name to 63 characters, because some Kubernetes name fields have this limit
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

{{- define "liveship.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "liveship.labels" -}}
helm.sh/chart: {{ include "liveship.chart" . }}
{{ include "liveship.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "liveship.selectorLabels" -}}
app.kubernetes.io/name: {{ include "liveship.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "liveship.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "liveship.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
names the auth Secret, which holds the keys NEXTAUTH_SECRET and ENCRYPTION_KEY
*/}}
{{- define "liveship.authSecretName" -}}
{{- if .Values.auth.existingSecret }}
{{- .Values.auth.existingSecret }}
{{- else }}
{{- printf "%s-auth" (include "liveship.fullname" .) }}
{{- end }}
{{- end }}

{{/*
names the MongoDB connection Secret, which holds the key MONGODB_URI
*/}}
{{- define "liveship.mongoSecretName" -}}
{{- if .Values.database.mongodb.existingSecret }}
{{- .Values.database.mongodb.existingSecret }}
{{- else }}
{{- printf "%s-mongo" (include "liveship.fullname" .) }}
{{- end }}
{{- end }}

{{/*
returns auth.url, else the address built from the ingress host and TLS setting,
else localhost:3000, which matches the kubectl port-forward of NOTES.txt.
NextAuth builds every login and callback redirect from this value, so it must be the address the browser uses.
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
returns the full name of the bundled mongodb subchart, as its common.names.fullname computes it with the alias "mongodb"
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
returns database.mongodb.uri, else the address of the bundled subchart.
The bundled replica set is reached through the name of each member in its headless Service,
because its replica set configuration holds these names, and with the replica set name that the driver checks.
MONGODB_DB (database.mongodb.dbName) selects the database, not the URI path.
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
returns "true" when DB_TYPE is sqlite, and "" otherwise, which is false in an `if`
*/}}
{{- define "liveship.sqlite" -}}
{{- if eq .Values.database.type "sqlite" }}true{{ end -}}
{{- end }}

{{/*
returns "true" when MONGODB_URI is set, whatever DB_TYPE is:
from database.mongodb.uri, database.mongodb.existingSecret or the bundled mongodb chart
*/}}
{{- define "liveship.mongodb" -}}
{{- if or .Values.database.mongodb.uri .Values.database.mongodb.existingSecret .Values.mongodb.enabled }}true{{ end -}}
{{- end }}

{{/*
sets fsGroup to 1001 on SQLite, so that the image user can write to the volume, unless podSecurityContext has its own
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
lists the sources common to every Liveship container, server and worker alike
*/}}
{{- define "liveship.envFrom" -}}
- configMapRef:
    name: {{ include "liveship.fullname" . }}-config
# needs Secrets whose keys are the variable names of the app, because envFrom cannot rename a key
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
completes liveship.env for the worker
*/}}
{{- define "liveship.workerEnv" -}}
- name: LINEAGE_INTERVAL_MINUTES
  value: {{ .Values.worker.lineageIntervalMinutes | quote }}
- name: DISCOVERY_REFRESH_MINUTES
  value: {{ .Values.worker.discoveryRefreshMinutes | quote }}
{{- end }}

{{/*
uses another name than the server, so that neither the server Deployment, its Service nor its PodDisruptionBudget selects the worker Pods
*/}}
{{- define "liveship.workerSelectorLabels" -}}
app.kubernetes.io/name: {{ include "liveship.name" . }}-worker
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: worker
{{- end }}

{{/*
silences the probe checks of kube-linter, because the worker serves no endpoint to check, and a probe that always passes would only hide that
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
returns auth.nextauthSecret, else the value of the existing Secret, else a new one on first install.
`lookup` returns nothing outside a cluster, so `helm template` generates a new value each time.
secret.yaml calls it only when auth.existingSecret is not set.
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
returns auth.encryptionKey, else the value of the existing Secret, else a new one, as liveship.nextauthSecret does.
The new value comes from sha256sum, because the app requires exactly 64 hex characters.
secret.yaml calls it only when auth.existingSecret is not set.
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
fails the render with a clear message, instead of letting a Pod fail at start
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
{{- fail "auth.encryptionKey must be exactly 64 hex characters (openssl rand -hex 32): the app refuses any other shape at startup." }}
{{- end }}
{{- end }}

