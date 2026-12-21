# Kellnr Helm-Chart

This repository provides a [Helm](https://helm.sh/) Chart for [Kellnr](https://kellnr.io), the Rust registry for self-hosting crates.

## Installation

Add the _Kellnr_ helm repository which contains _Kellnr_:

```bash
# Add  repository
helm repo add kellnr https://kellnr.github.io/helm

# Update to latest version
helm repo update
```

For a list of possible configuration flags see below: [Configuration](#configuration)

To install a minimal _Kellnr_ installation with in-memory storage run the command below. The in-memory storage variant is useful for testing but not recommended for production as all data (crates, users, ...) will be lost if the container restarts.

```bash
helm install kellnr kellnr/kellnr --set kellnr.origin.hostname="kellnr.example.com"
```

For a persistent _Kellnr_ instance, a _PersistentVolumeClaim_ (PVC) is needed. The helm chart can create a _PersistentVolumeClaim_ and _PersistentVolume_ (PV), if you don't have one already.

```bash
# Use an existing PersistentStorage (storage_name) to get a PersistentStorageClaim.
# The storage class can be overwritten with "pvc.storageClassName" and defaults to "manual".
helm install kellnr kellnr/kellnr \
    --set pvc.enabled=true --set pvc.name="storage_name" \
    --set kellnr.origin.hostname="kellnr.example.com"
```

```bash
# Create a new PersistentVolume and a corresponding claim. The host path e.g. "/mnt/kellnr" has to exists before the PV is created.
helm install kellnr kellnr/kellnr \
    --set pv.enabled=true --set pv.path="/mnt/kellnr" \
    --set pvc.enabled=true \
    --set kellnr.origin.hostname="kellnr.example.com"
```

For information about the _Cargo_ setup and default values, see the official [Kellnr documentation](https://kellnr.io/documentation).

## Upgrade

Upgrade _Kellnr_ by updating the Helm repository and applying the latest version.

```bash
# Update helm repositories
helm repo update

# Upgrade Kellnr
helm upgrade kellnr kellnr/kellnr
```

### Upgrade Notes

#### Chart version 6.13.0

- New optional setting `kellnr.registry.updateCheckEnabled`. See
  [Registry settings](#registry-settings). It requires Kellnr 7.7.0 or newer;
  older versions ignore it.

#### Chart version 6.12.0

- New optional settings `kellnr.metrics.*` for Prometheus metrics. See
  [Metrics](#metrics). They require Kellnr 7.6.0 or newer; older versions
  ignore them.

#### Chart version 6.10.0

- New optional settings `kellnr.banner.*` for a notice in the web UI. See
  [Banner](#banner). They require Kellnr 7.5.0 or newer; older versions ignore
  them.

#### Chart version 6.8.0

- New optional setting `kellnr.oauth2.autoProvisionReadOnly`. See
  [OAuth2 read-only provisioning](#oauth2-read-only-provisioning). It requires
  Kellnr 7.4.0 or newer; older versions ignore it.

#### Chart version 6.7.0

- New optional settings `kellnr.registry.cacheMaxSize`,
  `kellnr.registry.sponsorLinksEnabled` and `kellnr.webhooks.ignoreEnvProxy`,
  and a PostgreSQL connection string (`kellnr.postgres.connectionString` or
  `kellnr.postgres.connectionStringSecretRef`). See
  [Registry settings](#registry-settings) and
  [PostgreSQL connection string](#postgresql-connection-string). They require
  Kellnr 7.0.0 (cache size, webhook proxy), 6.13.0 (sponsor links) or 6.10.0
  (connection string) or newer; older versions ignore them.

#### Chart version 6.6.0

- New optional settings `kellnr.proxy.removeDeletedVersions`,
  `kellnr.cratesioFilter.minReleaseAgeSeconds` and
  `kellnr.cratesioFilter.minReleaseAgeExemptCrates`. See
  [Minimum release age](#minimum-release-age). They require Kellnr 7.1.0 or
  newer; older versions ignore them.

#### Chart version 6.5.0

- New optional setting `extraObjects` to deploy arbitrary additional Kubernetes
  resources with the release. See [Extra objects](#extra-objects).

#### Chart version 6.4.0

- New optional settings for the license filter: `kellnr.cratesioFilter.*` and
  `kellnr.registryFilter.*`. See [License filter](#license-filter). They
  require Kellnr 6.13.0 or newer; older versions ignore them.

#### Chart version 6.3.0

- Newer Kellnr images run Kellnr as the unprivileged `kellnr` user (uid 1000).
  The container starts as root to trust imported certificates and to take over
  data written by older images, then switches users. The default
  `securityContext` therefore adds the `CHOWN`, `SETUID` and `SETGID`
  capabilities. If you override `securityContext` and drop all capabilities,
  Kellnr keeps running as root and logs a warning. To run fully non-root, see
  [Security settings](#security-settings).
- The doc builder's cargo config is mounted for both the old
  (`/usr/local/cargo`) and the new (`/home/kellnr/.cargo`) `CARGO_HOME`.
- The doc builder token (`docBuilder.tokenSecretRef`) is visible to the build
  scripts of documented crates. Use a token of a dedicated read-only user.
- New optional settings: `kellnr.registry.authMaxFailedAttempts`,
  `kellnr.registry.authFailedAttemptsWindowSeconds`,
  `kellnr.docs.buildTimeoutSeconds`, `kellnr.docs.buildWrapper`,
  `kellnr.origin.cookieSecure` and `kellnr.webhooks.blockPrivateTargets`.

#### Chart version 6.0.0

**Breaking change: configuration is now split into a ConfigMap and a Secret.**

> For background on what changed and why, see the blog post:
> [A Safer Kellnr Helm Chart: Splitting Config and Secrets](https://kellnr.io/blog/helm-chart-v6).

Previously, `secret.enabled` switched the *entire* configuration between a ConfigMap
(default) and a Secret. The chart now always renders **both**: non-sensitive settings
go into a ConfigMap and sensitive ones (admin password and token, cookie signing key,
S3 keys, OAuth2 client secret) go into a Secret. Both are mounted into the pod, so
sensitive values are no longer stored in a plaintext ConfigMap.

Migration:

- `secret.enabled` and `secret.useExisting` have been **removed**.
  - If you used `secret.enabled: true` only to keep config out of a ConfigMap, no
    action is needed — sensitive values now live in a Secret automatically.
  - If you used `secret.useExisting: true` with a self-managed (e.g. SOPS-encrypted)
    Secret, set `secret.existingSecret: <your-secret-name>` instead. The chart then
    mounts your Secret in place of its own. Note that the Secret only needs to carry
    the sensitive `KELLNR_*` variables; non-sensitive ones come from the ConfigMap.
- New escape hatches: `extraEnvVars` (raw `EnvVar` list), `extraEnvVarsCM` and
  `extraEnvVarsSecret` (names of existing ConfigMaps/Secrets) let you inject arbitrary
  environment variables or mount your own config/secret alongside the chart's.
- The cookie signing key can now be sourced from an existing Secret via
  `kellnr.registry.cookieSigningKeySecretRef`. See [Cookie signing key](#cookie-signing-key).

Other notable changes in this release:

- **Health probes are now enabled by default**, hitting Kellnr's `/api/v1/health`
  endpoint (startup, liveness, readiness). Tune or disable them via the
  `startupProbe`/`livenessProbe`/`readinessProbe` values.
- **The ServiceAccount token is no longer mounted** (`serviceAccount.automountServiceAccountToken: false`),
  since Kellnr does not use the Kubernetes API. Set it back to `true` if you rely on it.
- New tuning settings exposed: `kellnr.registry.downloadTimeoutSeconds`,
  `downloadMaxConcurrent`, `downloadCounterFlushSeconds`, and
  `kellnr.s3.connectTimeoutSeconds`/`requestTimeoutSeconds`.
- A `values.schema.json` now validates values at install/template time (e.g. it
  requires `kellnr.origin.hostname`).

#### Chart version 5.0.0

The default data directory changed from `/opt/kdata` to `/var/lib/kellnr` to align with the new Kellnr Docker image defaults. If you're upgrading an existing installation and were using the default data directory, explicitly set `kellnr.registry.dataDir=/opt/kdata` in your values to maintain compatibility with your existing persistent volume.

## Testing

After installing or upgrading, you can run the chart's built-in smoke test, which
checks that Kellnr's `/api/v1/health` endpoint (below the
[path prefix](#path-prefix), if set) is reachable through its Service:

```bash
helm test kellnr
```

## Configuration

All settings can be set with the `--set name=value` flag on `helm install`. Some settings are required and have to be provided other are recommended for security reasons.

### Kellnr

Check the [documentation](https://kellnr.io/documentation) and the [values.yaml](./charts/kellnr/values.yaml) for possible configuration values.

#### Path prefix

Kellnr can be served below a URL path prefix, e.g. `https://example.com/kellnr`. The
prefix is set with `kellnr.origin.path` and falls back to `ingress.path` if unset.
It is used for Kellnr's own routes, the health probes, the `helm test` smoke test,
and the doc builder's Cargo configuration.

| Setting            | Required | Description                                                           | Default        |
|--------------------|----------|-----------------------------------------------------------------------|----------------|
| kellnr.origin.path | No       | URL path prefix Kellnr is served under. Falls back to `ingress.path`. | `ingress.path` |

When routing with the Gateway API HTTPRoute, set `kellnr.origin.path` to the same
value as `httproute.path`, unless your HTTPRoute strips the prefix with a
`URLRewrite` filter. `httproute.path` alone does not change Kellnr's prefix.

The `startupProbe.path`, `livenessProbe.path` and `readinessProbe.path` settings
default to `<prefix>/api/v1/health`. Explicitly set probe paths are used as-is.

#### Configuration storage (ConfigMap and Secret)

The chart renders Kellnr's configuration into two objects, both mounted into the pod
via `envFrom`:

- a **ConfigMap** (`configMap.name`) holding the non-sensitive settings, and
- a **Secret** (`secret.name`) holding the sensitive ones: the admin password and
  token, the cookie signing key, the PostgreSQL connection string, the S3 keys, the
  GCS service account key, and the OAuth2 client secret.

| Setting               | Required | Description                                                                                       | Default         |
|-----------------------|----------|---------------------------------------------------------------------------------------------------|-----------------|
| configMap.name        | No       | Name of the ConfigMap holding non-sensitive configuration.                                        | "kellnr-config" |
| secret.name           | No       | Name of the Secret holding sensitive configuration.                                               | "kellnr-secret" |
| secret.existingSecret | No       | Use an existing Secret (e.g. SOPS-managed) instead of creating one. The chart then mounts yours.  | ""              |

To add your own variables or mount additional ConfigMaps/Secrets, see
[Extra environment variables](#extra-environment-variables).

#### OAuth2 audience validation

Set `kellnr.oauth2.additionalAudiences` to a YAML list of trusted audiences
when an ID token may contain audiences in addition to Kellnr's configured
client ID. The configured client ID must still be present. The default is an
empty list.

```yaml
kellnr:
  oauth2:
    additionalAudiences:
      - audience-one
      - audience-two
```

The chart renders this as `KELLNR_OAUTH2__ADDITIONAL_AUDIENCES` in the
Kellnr ConfigMap.

#### OAuth2 read-only provisioning

Set `kellnr.oauth2.autoProvisionReadOnly` to create users that Kellnr
provisions on their first SSO login as read-only. They can download crates but
not publish them, until an admin grants them write access. Users that the admin
group claim makes admin are created with full access. The setting only applies
when a user is created, so later changes by an admin are kept. It is ignored if
`readOnlyGroupClaim` and `readOnlyGroupValue` are configured, as the identity
provider then decides.

```yaml
kellnr:
  oauth2:
    autoProvisionUsers: true
    autoProvisionReadOnly: true
```

#### Banner

Set `kellnr.banner` to show a notice to every web UI user under the header,
for example for a maintenance window. With `kellnr.registry.authRequired`, only
logged in users see it. Kellnr fails to start if the banner is enabled without
a message.

| Setting                    | Required | Description                                                                 | Default     |
|----------------------------|----------|-----------------------------------------------------------------------------|-------------|
| kellnr.banner.enabled      | No       | Show the banner.                                                            | null (false) |
| kellnr.banner.title        | No       | Title shown above the message.                                              | null (none) |
| kellnr.banner.message      | No       | Message in Markdown. Scripts, styles and forms are removed.                 | null ("")   |
| kellnr.banner.severity     | No       | `info`, `warning`, `error` or `success`. Unset shows no icon.               | null (none) |
| kellnr.banner.dismissible  | No       | Allow users to close the banner. It stays hidden in that browser until its content changes. | null (true) |

```yaml
kellnr:
  banner:
    enabled: true
    title: "Maintenance window"
    message: "Kellnr is read-only on **Saturday from 02:00 to 04:00**."
    severity: warning
```

#### Metrics

Set `kellnr.metrics.enabled` to serve Prometheus metrics at `/metrics` on the
Kellnr port. The endpoint accepts only the metrics token, sent as
`Authorization: Bearer <token>`. Kellnr fails to start if metrics are enabled
without a token of at least 32 characters. Requires Kellnr 7.6.0 or newer.

| Setting                            | Required | Description                                                                                  | Default          |
|------------------------------------|----------|----------------------------------------------------------------------------------------------|------------------|
| kellnr.metrics.enabled             | No       | Serve metrics at `/metrics`.                                                                 | null (false)     |
| kellnr.metrics.token               | No       | Bearer token for `/metrics`, at least 32 characters.                                         | ""               |
| kellnr.metrics.tokenSecretRef.name | No       | Name of an existing Secret with the token. Takes precedence over `kellnr.metrics.token`.     | ""               |
| kellnr.metrics.tokenSecretRef.key  | No       | Key in that Secret.                                                                          | "metricsToken"   |

```yaml
kellnr:
  metrics:
    enabled: true
    tokenSecretRef:
      name: kellnr-metrics
      key: metricsToken
```

To scrape the metrics with the Prometheus Operator, deploy a `ServiceMonitor`
through `extraObjects`:

```yaml
kellnr:
  metrics:
    enabled: true
    tokenSecretRef:
      name: kellnr-metrics
      key: metricsToken
extraObjects:
  - apiVersion: monitoring.coreos.com/v1
    kind: ServiceMonitor
    metadata:
      name: kellnr
    spec:
      selector:
        matchLabels:
          app.kubernetes.io/name: kellnr
          app.kubernetes.io/instance: "{{ .Release.Name }}"
      endpoints:
        - port: kellnr-api
          path: /metrics
          authorization:
            type: Bearer
            credentials:
              name: kellnr-metrics
              key: metricsToken
```

With a path prefix (`kellnr.origin.path`), the path is `<prefix>/metrics`. The
endpoint is also reachable through the ingress and protected only by the token.

#### Admin password and token

These credentials can also be set in any other secret and then referenced from this chart.

| Setting                               | Required | Description                                                                                       | Default                            |
|---------------------------------------|----------|---------------------------------------------------------------------------------------------------|------------------------------------|
| kellnr.setup.adminPwd                 | No       | Inline password for the default admin account.                                                    | "admin"                            |
| kellnr.setup.adminPwdSecretRef.name   | No       | Name of an existing Secret holding the password. Takes precedence over the inline value when set. | ""                                 |
| kellnr.setup.adminPwdSecretRef.key    | No       | Key within that Secret.                                                                           | "adminPwd"                         |
| kellnr.setup.adminToken               | No       | Inline read-write token for the default admin account.                                            | "Zy9HhJ02RJmg0GCrgLfaCVfU6IwDfhXD" |
| kellnr.setup.adminTokenSecretRef.name | No       | Name of an existing Secret holding the token. Takes precedence over the inline value when set.    | ""                                 |
| kellnr.setup.adminTokenSecretRef.key  | No       | Key within that Secret.                                                                           | "adminToken"                       |

Notes:

- Both fields have non-empty defaults, so the admin account always has credentials.
  Change them before exposing Kellnr.
- Provide a value inline to have the chart store it in its Secret, or point the
  matching `adminPwdSecretRef`/`adminTokenSecretRef` at a Secret you manage yourself.

#### Cookie signing key

Kellnr uses a cookie signing key to sign its session cookie. Setting it is recommended
for multi-replica setups so every replica shares the same key (otherwise users are
logged out when routed to a different replica). The key is sensitive and is stored in
the chart-managed Secret.

| Setting                                       | Required | Description                                                                                          | Default            |
|-----------------------------------------------|----------|------------------------------------------------------------------------------------------------------|--------------------|
| kellnr.registry.cookieSigningKey              | No       | Inline cookie signing key for `KELLNR_REGISTRY__COOKIE_SIGNING_KEY`. Must be at least 64 characters. | ""                 |
| kellnr.registry.cookieSigningKeySecretRef.name | No      | Name of an existing Secret holding the key. Takes precedence over the inline value when set.         | ""                 |
| kellnr.registry.cookieSigningKeySecretRef.key  | No      | Key within that Secret.                                                                              | "cookieSigningKey" |

Notes:

- If neither value is set, Kellnr generates a random key on startup (per pod).
- Provide the key inline to have the chart store it in its Secret, **or** point
  `cookieSigningKeySecretRef` at a Secret you manage yourself.

Inline example:

````yaml
kellnr:
  registry:
    cookieSigningKey: "<at least 64 characters>"
````

Existing-secret example:

````yaml
kellnr:
  registry:
    cookieSigningKeySecretRef:
      name: my-cookie-secret
      key: cookieSigningKey
````

#### Security settings

All values default to `null` or an empty list, which keeps Kellnr's own default.

| Setting                                          | Required | Description                                                                                                  | Default |
|--------------------------------------------------|----------|--------------------------------------------------------------------------------------------------------------|---------|
| kellnr.registry.authMaxFailedAttempts            | No       | Failed logins per username within the window before Kellnr answers with HTTP 429. `0` disables the limit.    | null (10) |
| kellnr.registry.authFailedAttemptsWindowSeconds  | No       | Length of the failed login window in seconds.                                                                | null (300) |
| kellnr.docs.buildTimeoutSeconds                  | No       | Maximum duration of a single rustdoc build. `0` disables the timeout.                                        | null (1800) |
| kellnr.docs.buildWrapper                         | No       | Command prefix for the rustdoc build process, e.g. a sandbox.                                                | [] |
| kellnr.origin.cookieSecure                       | No       | Force the `Secure` cookie flag, e.g. when TLS terminates at the ingress while `origin.protocol` is `http`.    | null (follows protocol) |
| kellnr.webhooks.blockPrivateTargets              | No       | Also refuse webhook deliveries to loopback and private networks. Link-local and cloud metadata addresses are always refused. | null (false) |
| kellnr.webhooks.ignoreEnvProxy                   | No       | Connect to webhook targets directly instead of through `HTTP_PROXY`/`HTTPS_PROXY`. Through a proxy, only the proxy's address can be checked against the blocked targets. | null (false) |

Building docs (`kellnr.docs.enabled`) runs the build scripts and proc macros of
every published crate inside the Kellnr pod, so only enable it for trusted
publishers or confine the build with `kellnr.docs.buildWrapper`.

To run the container fully non-root, drop the added capabilities and let
Kubernetes set the user and the volume group:

````yaml
podSecurityContext:
  runAsUser: 1000
  runAsGroup: 1000
  runAsNonRoot: true
  fsGroup: 1000
securityContext:
  capabilities:
    drop:
      - ALL
````

Imported certificates (`importCert`) are still trusted in this mode. Note that
`fsGroup` does not change the owner of `hostPath` volumes (`pv.enabled`), so
data written by older images there must be made writable for uid 1000 first.

#### Registry settings

| Setting                              | Required | Description                                                                                  | Default |
|--------------------------------------|----------|----------------------------------------------------------------------------------------------|---------|
| kellnr.registry.cacheMaxSize         | No       | Max total size of the in-memory crate cache in MB. `0` means only `cacheSize` limits it.     | null (0) |
| kellnr.registry.sponsorLinksEnabled  | No       | Show links to sponsor Kellnr in the web UI and the startup log.                              | null (true) |
| kellnr.registry.updateCheckEnabled   | No       | Ask api.github.com daily for a newer Kellnr release and link it in the web UI footer.        | null (true) |

#### PostgreSQL connection string

Instead of `address`, `port`, `db`, `user` and the password, Kellnr can take a
raw connection string, e.g. to set `sslmode` or other connection options.
`kellnr.postgres.enabled` must still be `true`. When a connection string is
set, the chart does not mount `kellnr.postgres.pwdSecretRef`, so that Secret
does not have to exist.

| Setting                                         | Required | Description                                                                                        | Default |
|-------------------------------------------------|----------|----------------------------------------------------------------------------------------------------|---------|
| kellnr.postgres.connectionString                | No       | Inline connection string, stored in the chart-managed Secret.                                      | "" |
| kellnr.postgres.connectionStringSecretRef.name  | No       | Name of an existing Secret holding the connection string. Takes precedence over the inline value.  | "" |
| kellnr.postgres.connectionStringSecretRef.key   | No       | Key within that Secret.                                                                            | "connectionString" |

````yaml
kellnr:
  postgres:
    enabled: true
    connectionStringSecretRef:
      name: kellnr-postgres
      key: uri
````

#### License filter

Kellnr can deny downloads of crates whose license is not allowed, separately
for the crates.io proxy (`kellnr.cratesioFilter`) and for crates hosted in
Kellnr (`kellnr.registryFilter`). Cargo shows the reason of a denied download.
Publishing is not filtered. Both sections have the same settings:

| Setting                                    | Required | Description                                                                                                      | Default |
|--------------------------------------------|----------|------------------------------------------------------------------------------------------------------------------|---------|
| kellnr.cratesioFilter.licenseEnabled       | No       | Deny downloads of crates whose license is not allowed.                                                           | null (false) |
| kellnr.cratesioFilter.licenseAllowed       | No       | Allowed SPDX license identifiers. An identifier also allows it with any `WITH` exception. Kellnr fails to start on an invalid identifier. | [] |
| kellnr.cratesioFilter.licenseUnknown       | No       | Decision for crates without a known or valid license: `deny` or `allow`.                                         | null (deny) |
| kellnr.cratesioFilter.licenseExemptCrates  | No       | Crates that are allowed regardless of their license.                                                             | [] |

Example that allows only permissive licenses from crates.io:

````yaml
kellnr:
  proxy:
    enabled: true
  cratesioFilter:
    licenseEnabled: true
    licenseAllowed: ["MIT", "Apache-2.0", "BSD-3-Clause"]
    licenseExemptCrates: ["ring"]
````

See the [Kellnr documentation](https://kellnr.io/documentation) for how
license expressions are evaluated.

#### Minimum release age

Kellnr can hold back new versions from the crates.io proxy until they are a
minimum age, so that a malicious release can be found before builds use it.
Younger versions are left out of the index and their downloads are denied.

| Setting                                         | Required | Description                                                                                         | Default |
|-------------------------------------------------|----------|-----------------------------------------------------------------------------------------------------|---------|
| kellnr.cratesioFilter.minReleaseAgeSeconds      | No       | Minimum age in seconds of a crates.io version before Kellnr serves it.                              | null (0, off) |
| kellnr.cratesioFilter.minReleaseAgeExemptCrates | No       | Crates whose versions are served regardless of the minimum age. Kellnr fails to start on an invalid name. | [] |
| kellnr.proxy.removeDeletedVersions              | No       | Remove crates and versions that crates.io deleted from the cache.                                   | null (false) |

Enable `removeDeletedVersions` together with the minimum release age.
Otherwise, a version that crates.io deletes while it is held back is served
once it is old enough.

````yaml
kellnr:
  proxy:
    enabled: true
    removeDeletedVersions: true
  cratesioFilter:
    minReleaseAgeSeconds: 259200 # 3 days
    minReleaseAgeExemptCrates: ["openssl"]
````

See the [Kellnr documentation](https://kellnr.io/documentation) for details.

#### Extra environment variables

To inject arbitrary environment variables or mount your own ConfigMap/Secret alongside
the chart's, use the `extraEnvVars*` settings.

| Setting             | Required | Description                                                        | Default |
|---------------------|----------|--------------------------------------------------------------------|---------|
| extraEnvVars        | No       | List of raw Kubernetes `EnvVar` objects (supports `valueFrom`).    | []      |
| extraEnvVarsCM      | No       | Name of an existing ConfigMap to load via `envFrom`.               | ""      |
| extraEnvVarsSecret  | No       | Name of an existing Secret to load via `envFrom`.                  | ""      |

````yaml
extraEnvVars:
  - name: AWS_REGION
    value: "eu-central-1"
extraEnvVarsSecret: my-aws-credentials
````

#### Extra objects

Use `extraObjects` to deploy additional Kubernetes resources (e.g. a `NetworkPolicy`,
`ServiceMonitor` or `ExternalSecret`) with the release, without a wrapper chart. Each
entry is either a YAML object or a string; both are rendered through Helm's `tpl`, so
template expressions are supported.

| Setting      | Required | Description                                             | Default |
|--------------|----------|---------------------------------------------------------|---------|
| extraObjects | No       | List of extra Kubernetes manifests (objects or strings). | []      |

````yaml
extraObjects:
  - apiVersion: networking.k8s.io/v1
    kind: NetworkPolicy
    metadata:
      name: "{{ .Release.Name }}-allow-ingress"
    spec:
      podSelector:
        matchLabels:
          app.kubernetes.io/name: kellnr
      policyTypes: ["Ingress"]
      ingress:
        - {}
  - |
    apiVersion: v1
    kind: ConfigMap
    metadata:
      name: {{ .Release.Name }}-extra
    data:
      namespace: {{ .Release.Namespace }}
````


### Service

Settings to configure the web-ui/API endpoint service and the crate index service.

| Setting          | Required | Description                                                   | Default   |
|------------------|----------|---------------------------------------------------------------|-----------|
| service.api.type | No       | Type of the service that exports the API and web-ui endpoint. | ClusterIP |
| service.api.port | No       | Port of the service that exports the API and web-ui endpoint. | 8000      |

### Ingress

Setting to configure the ingress route for the web-ui and API.

| Setting                | Required | Description                                                                       | Default            |
|------------------------|----------|-----------------------------------------------------------------------------------|--------------------|
| ingress.enabled        | No       | Enable an Kubernetes ingress route for _Kellnr_.                                  | true               |
| ingress.className      | No       | Set an ingress className.                                                         | ""                 |
| ingress.pathType       | No       | Set the ingress pathType.                                                         | "Prefix"           |
| ingress.path           | No       | Set the ingress path. Also Kellnr's path prefix if `kellnr.origin.path` is unset. | "/"                |
| ingress.annotations    | No       | Set ingress annotations.                                                          | {}                 |
| ingress.tls.secretName | No       | Set the secret name for a TLS certificate                                         | kellnr-cert-secret |

### TLS Certificate

Settings to configure a TLS certificate with cert-manager. **Important** If you use _Kellnr_ with TLS,
make sure to set `kellnr.origin.protocol` to `https`.

| Setting | Required | Description | Default |
| ---------------------- | -------- | ------------------------------------------------------------- | --------- |
| certificate.enabled | No | Enable automatic TLS certificate generation with cert-mananger. | false |
| certificate.secretName | No | The name of the certificate secret which an ingress can refer to. | kellnr-cert-secret |
| certificate.issuerRef.kind | No | The kind of the certificate issuer, e.g. _ClusterIssuer_, or _Issuer_ | ClusterIssuer |
| certificate.issuerRef.name | Yes (if enabled) | The name of the certificate issuer e.g. cert-manager | "" |

### Trust a Certificate

Besides the option of using a certificate to secure the access to _Kellnr_, you can import a certificate into _Kellnr_ which it will trust as a
root certificate.

> Kellnr needs to trust it's own root certificate to be able to generate Rustdocs automatically!

If you use a self-signed certificate that is not trusted by default, you can import it into _Kellnr_ on application startup.

| Setting | Required | Description | Default |
| ---------------------- | -------- | ------------------------------------------------------------- | --------- |
| importCert.enabled | No | Enable the import of a root certificate to trust | false |
| importCert.useExisting | No | If you have an existing _ConfigMap_ that contains a certificate, set this flag to _true_, else a new _ConfigMap_ is created.  | false |
| importCert.configMapName | No | Set the name of the created or existing _ConfigMap_ to use. | "kellnr-cert" |
| importCert.volumeName | No | The volume name under which the _ConfigMap_ is mounted into the pod. | "kellnr-cert-storage" |
| importCert.certificate | No | The certificate to trust in the standard PEM format. See example below. | "" |

Example for `importCert.certificate`:

```yaml
importCert:
  enabled: true
  certificate: |
    —–BEGIN CERTIFICATE—–
    MIIDdTCCAl2gAwIBAgILBAAAAAABFUtaw5QwDQYJKoZIhvcNAQEFBQAwVzELMAkG
    YWxTaWduIG52LXNhMRAwDgYDVQQLEwdSb290IENBMRswGQYDVQQDExJHbG9iYWxT
    aWduIFJvb3QgQ0EwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAwggEKAoIBAQDaDuaZ
    …
    jc6j40+Kfvvxi4Mla+pIH/EqsLmVEQS98GPR4mdmzxzdzxtIK+6NiY6arymAZavp
    38NflNUVyRRBnMRddWQVDf9VMOyGj/8N7yy5Y0b2qvzfvGn9LhJIZJrglfCm7ymP
    HMUfpIBvFSDJ3gyICh3WZlXi/EjJKSZp4A==
    —–END CERTIFICATE—–
```

### DNS

You can set DNS servers for _Kellnr_ which should be used instead of the default one.

> Kellnr needs to be able to resolve it's own domain name, to be able to generate Rustdocs automatically.

| Setting                   | Required | Description                      | Default |
|---------------------------|----------|----------------------------------|---------|
| dns.enabled               | No       | Enable an additional _dnsPolicy_ | false   |
| dns.dnsPolicy             | No       | Set the _dnsPolicy_              | "None"  |
| dns.dnsConfig.nameservers | No       | List of nameservers to use.      | - ""    |
| dns.dnsConfig.searches    | No       | List of searches to use.         | - ""    |

### Persistence

A _PersistentVolume_ can be created for _Kellnr_ to hold all stored data.

| Setting             | Required         | Description                                                        | Default |
| ------------------- | ---------------- | ------------------------------------------------------------------ | ------- |
| pv.enabled          | No               | Enable a _PersistentVolume_ to store the data from _Kellnr_        | false   |
| pv.name             | No               | Name of the _PersistentVolume_                                     | kellnr  |
| pv.storageClassName | No               | storageClassName of the _PersistentVolume_                         | manual  |
| pv.storage          | No               | Size of the storage.                                               | 5Gi   |
| pv.path             | Yes (if enabled) | Host path to the storage. Needs to exists before the PV is created | ""      |

A _PersistentVolumeClaim_ can be used by _Kellnr_ to hold all stored data.

| Setting              | Required | Description                                                      | Default |
| -------------------- | -------- | ---------------------------------------------------------------- | ------- |
| pvc.enabled          | No       | Enable a _PersistentVolumeClaim_ to store the data from _Kellnr_ | false   |
| pvc.name             | No       | Name of the _PersistentVolumeClaim_                              | kellnr  |
| pvc.storageClassName | No       | storageClassName of the _PersistentVolumeClaim_                  | manual  |
| pvc.storage          | No       | Size of the storage.                                             | 5Gi   |

For a full set of possible variables see: [values.yaml](./charts/kellnr/values.yaml)

### S3 storage

When _Kellnr_ uses S3-compatible object storage (`kellnr.s3.enabled`), the access and
secret keys are sensitive and stored in the chart-managed Secret. Each can be provided
inline or sourced from an existing Secret you manage yourself.

| Setting                           | Required | Description                                                                                         | Default     |
|-----------------------------------|----------|-----------------------------------------------------------------------------------------------------|-------------|
| kellnr.s3.accessKey               | No       | Inline S3 access key.                                                                               | ""          |
| kellnr.s3.accessKeySecretRef.name | No       | Name of an existing Secret holding the access key. Takes precedence over the inline value when set. | ""          |
| kellnr.s3.accessKeySecretRef.key  | No       | Key within that Secret.                                                                             | "accessKey" |
| kellnr.s3.secretKey               | No       | Inline S3 secret key.                                                                               | ""          |
| kellnr.s3.secretKeySecretRef.name | No       | Name of an existing Secret holding the secret key. Takes precedence over the inline value when set. | ""          |
| kellnr.s3.secretKeySecretRef.key  | No       | Key within that Secret.                                                                             | "secretKey" |

Crates, cached crates.io crates and toolchains are stored in S3 when it is enabled.
Generated docs are only stored in S3 if `kellnr.s3.docs_bucket` is set; otherwise they
stay on the local disk.

For the full set of S3 options see: [values.yaml](./charts/kellnr/values.yaml)

### GCS storage

_Kellnr_ can use Google Cloud Storage (`kellnr.gcs.enabled`) instead of S3. Only one
of the two can be enabled. As with S3, generated docs are only stored in GCS if
`kellnr.gcs.docs_bucket` is set.

Kellnr authenticates with Application Default Credentials. On GKE, use Workload
Identity by annotating the chart's ServiceAccount, e.g.
`serviceAccount.annotations."iam.gke.io/gcp-service-account"`. Alternatively, provide a
service account key JSON, which is passed to Kellnr as `GOOGLE_SERVICE_ACCOUNT_KEY`.

| Setting                                    | Required | Description                                                                                                       | Default             |
|--------------------------------------------|----------|-------------------------------------------------------------------------------------------------------------------|---------------------|
| kellnr.gcs.enabled                         | No       | Store crates in Google Cloud Storage.                                                                             | false               |
| kellnr.gcs.serviceAccountKey               | No       | Inline service account key JSON.                                                                                  | ""                  |
| kellnr.gcs.serviceAccountKeySecretRef.name | No       | Name of an existing Secret holding the service account key JSON. Takes precedence over the inline value when set. | ""                  |
| kellnr.gcs.serviceAccountKeySecretRef.key  | No       | Key within that Secret.                                                                                           | "serviceAccountKey" |
| kellnr.gcs.crates_bucket                   | No       | Bucket for crates.                                                                                                | "kellnr-crates"     |
| kellnr.gcs.cratesio_bucket                 | No       | Bucket for cached crates.io crates.                                                                               | "kellnr-cratesio"   |
| kellnr.gcs.toolchain_bucket                | No       | Bucket for toolchains.                                                                                            | "kellnr-toolchains" |
| kellnr.gcs.docs_bucket                     | No       | Bucket for generated docs. Docs stay on local disk if unset.                                                      | unset               |

For the full set of GCS options see: [values.yaml](./charts/kellnr/values.yaml)

## Feedback

If the Helm Chart does not work for you for any reason or you need a feature, feel free to create a Github issue.

## Release a new version

Run the following steps to release a new version of the chart.

1. Change the `appVersion` in [Chart.yaml](./charts/kellnr/Chart.yaml) to the current image version.
2. Increase the `version` in [Chart.yaml](./charts/kellnr/Chart.yaml).
3. Push or create a Pull-Request to the `main`/`master` branch.

CI publishes the release. Its release notes are generated from the pull requests
merged since the previous chart release and grouped by label (see
[release.yml](./.github/release.yml)).
