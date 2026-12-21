{{/*
Expand the name of the chart.
*/}}
{{- define "kellnr.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "kellnr.fullname" -}}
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
Create chart name and version as used by the chart label.
*/}}
{{- define "kellnr.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "kellnr.labels" -}}
helm.sh/chart: {{ include "kellnr.chart" . }}
{{ include "kellnr.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "kellnr.selectorLabels" -}}
app.kubernetes.io/name: {{ include "kellnr.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "kellnr.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "kellnr.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Decide the proxy port number to use if set to auto
*/}}
{{- define "kellnr.serviceOriginPort" -}}
{{- if eq .Values.kellnr.origin.protocol "https" }}
{{- default 443 .Values.kellnr.origin.port }}
{{- else }}
{{- default 80 .Values.kellnr.origin.port }}
{{- end }}
{{- end }}

{{/*
Cookie signing key used by Kellnr.
- If user provided a value, enforce min length (>= 64 bytes/chars) and return it.
- If not provided, return empty string so the env var can be omitted entirely.

Note: Helm templates don't have a "bytes" unit here; we can only validate string length.
*/}}
{{- define "kellnr.cookieSigningKey" -}}
{{- $key := default "" .Values.kellnr.registry.cookieSigningKey -}}
{{- if ne $key "" -}}
  {{- if lt (len $key) 64 -}}
    {{- fail "kellnr.registry.cookieSigningKey must be at least 64 characters" -}}
  {{- end -}}
  {{- $key -}}
{{- else -}}
  {{- "" -}}
{{- end -}}
{{- end }}

{{/*
Generate non-sensitive Kellnr environment variables (rendered into the ConfigMap).
Sensitive values are rendered separately by "kellnr.secretEnvVars".
Only generate variables if they are explicitly set (not null) in values.yaml.
Note: We avoid using "{{- if" and "{{- end" inside to prevent stripping newlines between variables.
*/}}
{{- define "kellnr.configEnvVars" -}}
{{ if not (eq .Values.kellnr.registry.dataDir nil) }}
KELLNR_REGISTRY__DATA_DIR: {{ .Values.kellnr.registry.dataDir | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.sessionAgeSeconds nil) }}
KELLNR_REGISTRY__SESSION_AGE_SECONDS: {{ .Values.kellnr.registry.sessionAgeSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.cacheSize nil) }}
KELLNR_REGISTRY__CACHE_SIZE: {{ .Values.kellnr.registry.cacheSize | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.cacheMaxSize nil) }}
KELLNR_REGISTRY__CACHE_MAX_SIZE: {{ .Values.kellnr.registry.cacheMaxSize | int64 | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.sponsorLinksEnabled nil) }}
KELLNR_REGISTRY__SPONSOR_LINKS_ENABLED: {{ .Values.kellnr.registry.sponsorLinksEnabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.updateCheckEnabled nil) }}
KELLNR_REGISTRY__UPDATE_CHECK_ENABLED: {{ .Values.kellnr.registry.updateCheckEnabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.maxCrateSize nil) }}
KELLNR_REGISTRY__MAX_CRATE_SIZE: {{ .Values.kellnr.registry.maxCrateSize | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.maxDbConnections nil) }}
KELLNR_REGISTRY__MAX_DB_CONNECTIONS: {{ .Values.kellnr.registry.maxDbConnections | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.authRequired nil) }}
KELLNR_REGISTRY__AUTH_REQUIRED: {{ .Values.kellnr.registry.authRequired | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.allowOwnerlessCrates nil) }}
KELLNR_REGISTRY__ALLOW_OWNERLESS_CRATES: {{ .Values.kellnr.registry.allowOwnerlessCrates | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.token.cache.enabled nil) }}
KELLNR_REGISTRY__TOKEN_CACHE_ENABLED: {{ .Values.kellnr.registry.token.cache.enabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.token.cache.ttlSeconds nil) }}
KELLNR_REGISTRY__TOKEN_CACHE_TTL_SECONDS: {{ .Values.kellnr.registry.token.cache.ttlSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.token.cache.maxCapacity nil) }}
KELLNR_REGISTRY__TOKEN_CACHE_MAX_CAPACITY: {{ .Values.kellnr.registry.token.cache.maxCapacity | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.token.db.retryCount nil) }}
KELLNR_REGISTRY__TOKEN_DB_RETRY_COUNT: {{ .Values.kellnr.registry.token.db.retryCount | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.token.db.retryDelayMs nil) }}
KELLNR_REGISTRY__TOKEN_DB_RETRY_DELAY_MS: {{ .Values.kellnr.registry.token.db.retryDelayMs | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.downloadTimeoutSeconds nil) }}
KELLNR_REGISTRY__DOWNLOAD_TIMEOUT_SECONDS: {{ .Values.kellnr.registry.downloadTimeoutSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.downloadMaxConcurrent nil) }}
KELLNR_REGISTRY__DOWNLOAD_MAX_CONCURRENT: {{ .Values.kellnr.registry.downloadMaxConcurrent | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.downloadCounterFlushSeconds nil) }}
KELLNR_REGISTRY__DOWNLOAD_COUNTER_FLUSH_SECONDS: {{ .Values.kellnr.registry.downloadCounterFlushSeconds | quote }}
{{ end }}
{{ if .Values.kellnr.registry.requiredCrateFields }}
KELLNR_REGISTRY__REQUIRED_CRATE_FIELDS: {{ .Values.kellnr.registry.requiredCrateFields | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.newCratesRestricted nil) }}
KELLNR_REGISTRY__NEW_CRATES_RESTRICTED: {{ .Values.kellnr.registry.newCratesRestricted | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.authMaxFailedAttempts nil) }}
KELLNR_REGISTRY__AUTH_MAX_FAILED_ATTEMPTS: {{ .Values.kellnr.registry.authMaxFailedAttempts | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registry.authFailedAttemptsWindowSeconds nil) }}
KELLNR_REGISTRY__AUTH_FAILED_ATTEMPTS_WINDOW_SECONDS: {{ .Values.kellnr.registry.authFailedAttemptsWindowSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.docs.enabled nil) }}
KELLNR_DOCS__ENABLED: {{ .Values.kellnr.docs.enabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.docs.maxSize nil) }}
KELLNR_DOCS__MAX_SIZE: {{ .Values.kellnr.docs.maxSize | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.docs.buildTimeoutSeconds nil) }}
KELLNR_DOCS__BUILD_TIMEOUT_SECONDS: {{ .Values.kellnr.docs.buildTimeoutSeconds | quote }}
{{ end }}
{{ with .Values.kellnr.docs.buildWrapper }}
KELLNR_DOCS__BUILD_WRAPPER: {{ join "," . | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.docs.buildHistorySize nil) }}
KELLNR_DOCS__BUILD_HISTORY_SIZE: {{ .Values.kellnr.docs.buildHistorySize | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.proxy.enabled nil) }}
KELLNR_PROXY__ENABLED: {{ .Values.kellnr.proxy.enabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.proxy.numThreads nil) }}
KELLNR_PROXY__NUM_THREADS: {{ .Values.kellnr.proxy.numThreads | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.proxy.downloadOnUpdate nil) }}
KELLNR_PROXY__DOWNLOAD_ON_UPDATE: {{ .Values.kellnr.proxy.downloadOnUpdate | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.proxy.removeDeletedVersions nil) }}
KELLNR_PROXY__REMOVE_DELETED_VERSIONS: {{ .Values.kellnr.proxy.removeDeletedVersions | quote }}
{{ end }}
{{ if .Values.kellnr.proxy.url }}
KELLNR_PROXY__URL: {{ .Values.kellnr.proxy.url | quote }}
{{ end }}
{{ if .Values.kellnr.proxy.index }}
KELLNR_PROXY__INDEX: {{ .Values.kellnr.proxy.index | quote }}
{{ end }}
{{ if .Values.kellnr.proxy.api }}
KELLNR_PROXY__API: {{ .Values.kellnr.proxy.api | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.proxy.connectTimeoutSeconds nil) }}
KELLNR_PROXY__CONNECT_TIMEOUT_SECONDS: {{ .Values.kellnr.proxy.connectTimeoutSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.proxy.requestTimeoutSeconds nil) }}
KELLNR_PROXY__REQUEST_TIMEOUT_SECONDS: {{ .Values.kellnr.proxy.requestTimeoutSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.proxy.userAgent nil) }}
KELLNR_PROXY__USER_AGENT: {{ .Values.kellnr.proxy.userAgent | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.log.level nil) }}
KELLNR_LOG__LEVEL: {{ .Values.kellnr.log.level | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.log.format nil) }}
KELLNR_LOG__FORMAT: {{ .Values.kellnr.log.format | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.log.levelWebServer nil) }}
KELLNR_LOG__LEVEL_WEB_SERVER: {{ .Values.kellnr.log.levelWebServer | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.local.ip nil) }}
KELLNR_LOCAL__IP: {{ .Values.kellnr.local.ip | quote }}
{{ end }}
KELLNR_LOCAL__PORT: {{ .Values.service.api.port | quote }}
KELLNR_ORIGIN__HOSTNAME: {{ required "A valid hostname, where Kellnr will be reachable is required." .Values.kellnr.origin.hostname | quote }}
{{ with .Values.kellnr.origin.path | default .Values.ingress.path }}
KELLNR_ORIGIN__PATH: {{ . | quote }}
{{ end }}
KELLNR_ORIGIN__PORT: {{ include "kellnr.serviceOriginPort" . | quote }}
{{ if not (eq .Values.kellnr.origin.protocol nil) }}
KELLNR_ORIGIN__PROTOCOL: {{ .Values.kellnr.origin.protocol | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.origin.cookieSecure nil) }}
KELLNR_ORIGIN__COOKIE_SECURE: {{ .Values.kellnr.origin.cookieSecure | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.webhooks.blockPrivateTargets nil) }}
KELLNR_WEBHOOKS__BLOCK_PRIVATE_TARGETS: {{ .Values.kellnr.webhooks.blockPrivateTargets | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.webhooks.ignoreEnvProxy nil) }}
KELLNR_WEBHOOKS__IGNORE_ENV_PROXY: {{ .Values.kellnr.webhooks.ignoreEnvProxy | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.cratesioFilter.licenseEnabled nil) }}
KELLNR_CRATESIO_FILTER__LICENSE_ENABLED: {{ .Values.kellnr.cratesioFilter.licenseEnabled | quote }}
{{ end }}
{{ with .Values.kellnr.cratesioFilter.licenseAllowed }}
KELLNR_CRATESIO_FILTER__LICENSE_ALLOWED: {{ join "," . | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.cratesioFilter.licenseUnknown nil) }}
KELLNR_CRATESIO_FILTER__LICENSE_UNKNOWN: {{ .Values.kellnr.cratesioFilter.licenseUnknown | quote }}
{{ end }}
{{ with .Values.kellnr.cratesioFilter.licenseExemptCrates }}
KELLNR_CRATESIO_FILTER__LICENSE_EXEMPT_CRATES: {{ join "," . | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.cratesioFilter.minReleaseAgeSeconds nil) }}
KELLNR_CRATESIO_FILTER__MIN_RELEASE_AGE_SECONDS: {{ .Values.kellnr.cratesioFilter.minReleaseAgeSeconds | int64 | quote }}
{{ end }}
{{ with .Values.kellnr.cratesioFilter.minReleaseAgeExemptCrates }}
KELLNR_CRATESIO_FILTER__MIN_RELEASE_AGE_EXEMPT_CRATES: {{ join "," . | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registryFilter.licenseEnabled nil) }}
KELLNR_REGISTRY_FILTER__LICENSE_ENABLED: {{ .Values.kellnr.registryFilter.licenseEnabled | quote }}
{{ end }}
{{ with .Values.kellnr.registryFilter.licenseAllowed }}
KELLNR_REGISTRY_FILTER__LICENSE_ALLOWED: {{ join "," . | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.registryFilter.licenseUnknown nil) }}
KELLNR_REGISTRY_FILTER__LICENSE_UNKNOWN: {{ .Values.kellnr.registryFilter.licenseUnknown | quote }}
{{ end }}
{{ with .Values.kellnr.registryFilter.licenseExemptCrates }}
KELLNR_REGISTRY_FILTER__LICENSE_EXEMPT_CRATES: {{ join "," . | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.postgres.enabled nil) }}
KELLNR_POSTGRESQL__ENABLED: {{ .Values.kellnr.postgres.enabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.postgres.address nil) }}
KELLNR_POSTGRESQL__ADDRESS: {{ .Values.kellnr.postgres.address | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.postgres.port nil) }}
KELLNR_POSTGRESQL__PORT: {{ .Values.kellnr.postgres.port | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.postgres.user nil) }}
KELLNR_POSTGRESQL__USER: {{ .Values.kellnr.postgres.user | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.postgres.db nil) }}
KELLNR_POSTGRESQL__DB: {{ .Values.kellnr.postgres.db | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.enabled nil) }}
KELLNR_S3__ENABLED: {{ .Values.kellnr.s3.enabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.region nil) }}
KELLNR_S3__REGION: {{ .Values.kellnr.s3.region | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.endpoint nil) }}
KELLNR_S3__ENDPOINT: {{ .Values.kellnr.s3.endpoint | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.connectTimeoutSeconds nil) }}
KELLNR_S3__CONNECT_TIMEOUT_SECONDS: {{ .Values.kellnr.s3.connectTimeoutSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.requestTimeoutSeconds nil) }}
KELLNR_S3__REQUEST_TIMEOUT_SECONDS: {{ .Values.kellnr.s3.requestTimeoutSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.allowHttp nil) }}
KELLNR_S3__ALLOW_HTTP: {{ .Values.kellnr.s3.allowHttp | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.crates_bucket nil) }}
KELLNR_S3__CRATES_BUCKET: {{ .Values.kellnr.s3.crates_bucket | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.cratesio_bucket nil) }}
KELLNR_S3__CRATESIO_BUCKET: {{ .Values.kellnr.s3.cratesio_bucket | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.docs_bucket nil) }}
KELLNR_S3__DOCS_BUCKET: {{ .Values.kellnr.s3.docs_bucket | quote }}
{{ end }}
{{ if and .Values.kellnr.s3.enabled .Values.kellnr.gcs.enabled }}
{{ fail "kellnr.s3.enabled and kellnr.gcs.enabled are mutually exclusive." }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.enabled nil) }}
KELLNR_GCS__ENABLED: {{ .Values.kellnr.gcs.enabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.endpoint nil) }}
KELLNR_GCS__ENDPOINT: {{ .Values.kellnr.gcs.endpoint | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.allowHttp nil) }}
KELLNR_GCS__ALLOW_HTTP: {{ .Values.kellnr.gcs.allowHttp | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.skipSignature nil) }}
KELLNR_GCS__SKIP_SIGNATURE: {{ .Values.kellnr.gcs.skipSignature | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.connectTimeoutSeconds nil) }}
KELLNR_GCS__CONNECT_TIMEOUT_SECONDS: {{ .Values.kellnr.gcs.connectTimeoutSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.requestTimeoutSeconds nil) }}
KELLNR_GCS__REQUEST_TIMEOUT_SECONDS: {{ .Values.kellnr.gcs.requestTimeoutSeconds | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.crates_bucket nil) }}
KELLNR_GCS__CRATES_BUCKET: {{ .Values.kellnr.gcs.crates_bucket | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.cratesio_bucket nil) }}
KELLNR_GCS__CRATESIO_BUCKET: {{ .Values.kellnr.gcs.cratesio_bucket | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.docs_bucket nil) }}
KELLNR_GCS__DOCS_BUCKET: {{ .Values.kellnr.gcs.docs_bucket | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.gcs.toolchain_bucket nil) }}
KELLNR_GCS__TOOLCHAIN_BUCKET: {{ .Values.kellnr.gcs.toolchain_bucket | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.oauth2.enabled nil) }}
KELLNR_OAUTH2__ENABLED: {{ .Values.kellnr.oauth2.enabled | quote }}
{{ end }}
{{ if .Values.kellnr.oauth2.issuerUrl }}
KELLNR_OAUTH2__ISSUER_URL: {{ .Values.kellnr.oauth2.issuerUrl | quote }}
{{ end }}
{{ if .Values.kellnr.oauth2.clientId }}
KELLNR_OAUTH2__CLIENT_ID: {{ .Values.kellnr.oauth2.clientId | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.oauth2.additionalAudiences nil) }}
KELLNR_OAUTH2__ADDITIONAL_AUDIENCES: {{ .Values.kellnr.oauth2.additionalAudiences | join "," | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.oauth2.scopes nil) }}
KELLNR_OAUTH2__SCOPES: {{ .Values.kellnr.oauth2.scopes | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.oauth2.autoProvisionUsers nil) }}
KELLNR_OAUTH2__AUTO_PROVISION_USERS: {{ .Values.kellnr.oauth2.autoProvisionUsers | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.oauth2.autoProvisionReadOnly nil) }}
KELLNR_OAUTH2__AUTO_PROVISION_READ_ONLY: {{ .Values.kellnr.oauth2.autoProvisionReadOnly | quote }}
{{ end }}
{{ if .Values.kellnr.oauth2.adminGroupClaim }}
KELLNR_OAUTH2__ADMIN_GROUP_CLAIM: {{ .Values.kellnr.oauth2.adminGroupClaim | quote }}
{{ end }}
{{ if .Values.kellnr.oauth2.adminGroupValue }}
KELLNR_OAUTH2__ADMIN_GROUP_VALUE: {{ .Values.kellnr.oauth2.adminGroupValue | quote }}
{{ end }}
{{ if .Values.kellnr.oauth2.readOnlyGroupClaim }}
KELLNR_OAUTH2__READ_ONLY_GROUP_CLAIM: {{ .Values.kellnr.oauth2.readOnlyGroupClaim | quote }}
{{ end }}
{{ if .Values.kellnr.oauth2.readOnlyGroupValue }}
KELLNR_OAUTH2__READ_ONLY_GROUP_VALUE: {{ .Values.kellnr.oauth2.readOnlyGroupValue | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.oauth2.buttonText nil) }}
KELLNR_OAUTH2__BUTTON_TEXT: {{ .Values.kellnr.oauth2.buttonText | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.oauth2.enforced nil) }}
KELLNR_OAUTH2__ENFORCED: {{ .Values.kellnr.oauth2.enforced | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.oauth2.autoRedirect nil) }}
KELLNR_OAUTH2__AUTO_REDIRECT: {{ .Values.kellnr.oauth2.autoRedirect | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.banner.enabled nil) }}
KELLNR_BANNER__ENABLED: {{ .Values.kellnr.banner.enabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.banner.title nil) }}
KELLNR_BANNER__TITLE: {{ .Values.kellnr.banner.title | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.banner.message nil) }}
KELLNR_BANNER__MESSAGE: {{ .Values.kellnr.banner.message | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.banner.severity nil) }}
KELLNR_BANNER__SEVERITY: {{ .Values.kellnr.banner.severity | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.banner.dismissible nil) }}
KELLNR_BANNER__DISMISSIBLE: {{ .Values.kellnr.banner.dismissible | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.metrics.enabled nil) }}
KELLNR_METRICS__ENABLED: {{ .Values.kellnr.metrics.enabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.toolchain.enabled nil) }}
KELLNR_TOOLCHAIN__ENABLED: {{ .Values.kellnr.toolchain.enabled | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.toolchain.maxSize nil) }}
KELLNR_TOOLCHAIN__MAX_SIZE: {{ .Values.kellnr.toolchain.maxSize | quote }}
{{ end }}
{{ if not (eq .Values.kellnr.s3.toolchain_bucket nil) }}
KELLNR_S3__TOOLCHAIN_BUCKET: {{ .Values.kellnr.s3.toolchain_bucket | quote }}
{{ end }}
{{- end }}

{{/*
Generate sensitive Kellnr environment variables (rendered into the Secret).
A value is omitted when it is sourced from an existing secret via a *SecretRef,
so it is injected directly into the container via secretKeyRef instead.
Note: We avoid using "{{- if" and "{{- end" inside to prevent stripping newlines between variables.
*/}}
{{- define "kellnr.secretEnvVars" -}}
{{ if and (not (eq .Values.kellnr.setup.adminPwd nil)) (not .Values.kellnr.setup.adminPwdSecretRef.name) }}
KELLNR_SETUP__ADMIN_PWD: {{ .Values.kellnr.setup.adminPwd | quote }}
{{ end }}
{{ if and (not (eq .Values.kellnr.setup.adminToken nil)) (not .Values.kellnr.setup.adminTokenSecretRef.name) }}
KELLNR_SETUP__ADMIN_TOKEN: {{ .Values.kellnr.setup.adminToken | quote }}
{{ end }}
{{ $cookieKey := include "kellnr.cookieSigningKey" . }}
{{ if and (ne $cookieKey "") (not .Values.kellnr.registry.cookieSigningKeySecretRef.name) }}
KELLNR_REGISTRY__COOKIE_SIGNING_KEY: {{ $cookieKey | quote }}
{{ end }}
{{ if and .Values.kellnr.s3.accessKey (not .Values.kellnr.s3.accessKeySecretRef.name) }}
KELLNR_S3__ACCESS_KEY: {{ .Values.kellnr.s3.accessKey | quote }}
{{ end }}
{{ if and .Values.kellnr.s3.secretKey (not .Values.kellnr.s3.secretKeySecretRef.name) }}
KELLNR_S3__SECRET_KEY: {{ .Values.kellnr.s3.secretKey | quote }}
{{ end }}
{{ if and .Values.kellnr.gcs.serviceAccountKey (not .Values.kellnr.gcs.serviceAccountKeySecretRef.name) }}
GOOGLE_SERVICE_ACCOUNT_KEY: {{ .Values.kellnr.gcs.serviceAccountKey | quote }}
{{ end }}
{{ if and .Values.kellnr.postgres.connectionString (not .Values.kellnr.postgres.connectionStringSecretRef.name) }}
KELLNR_POSTGRESQL__CONNECTION_STRING: {{ .Values.kellnr.postgres.connectionString | quote }}
{{ end }}
{{ if and .Values.kellnr.oauth2.clientSecret (not .Values.kellnr.oauth2.clientSecretRef.name) }}
KELLNR_OAUTH2__CLIENT_SECRET: {{ .Values.kellnr.oauth2.clientSecret | quote }}
{{ end }}
{{ if and .Values.kellnr.metrics.token (not .Values.kellnr.metrics.tokenSecretRef.name) }}
KELLNR_METRICS__TOKEN: {{ .Values.kellnr.metrics.token | quote }}
{{ end }}
{{- end }}

{{/*
URL path prefix Kellnr serves all routes under, without a trailing slash.
Uses kellnr.origin.path and falls back to ingress.path. Empty if Kellnr is served at the root.
*/}}
{{- define "kellnr.pathPrefix" -}}
{{- .Values.kellnr.origin.path | default .Values.ingress.path | default "" | trim | trimSuffix "/" -}}
{{- end }}

{{/*
Build the origin URL (protocol + hostname + optional port).
Omits the port when it matches the default for the protocol (443 for https, 80 for http).
*/}}
{{- define "kellnr.originUrl" -}}
{{- $protocol := default "http" .Values.kellnr.origin.protocol -}}
{{- $port := include "kellnr.serviceOriginPort" . | int -}}
{{- $defaultPort := 80 -}}
{{- if eq $protocol "https" -}}
  {{- $defaultPort = 443 -}}
{{- end -}}
{{- if eq (int $port) (int $defaultPort) -}}
{{- printf "%s://%s" $protocol .Values.kellnr.origin.hostname -}}
{{- else -}}
{{- printf "%s://%s:%d" $protocol .Values.kellnr.origin.hostname $port -}}
{{- end -}}
{{- end }}
