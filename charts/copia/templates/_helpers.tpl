{{/* vim: set filetype=mustache: */}}
{{/*
Expand the name of the chart.
*/}}
{{- define "app.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Expand the name of the chart.
*/}}
{{- define "app.conversion-manager.name" -}}
{{- default "conversion-manager" .Values.conversion_manager_service.nameOverride | trunc 43 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
The components in this chart create additional resources that expand the longest created name strings.
The longest name that gets created adds an extra 20 characters, so truncation should be 63-20=43.
*/}}
{{- define "app.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 43 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 43 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 43 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Fullname suffixed with -cm
Adds the 43 char truncation to app.fullname
*/}}
{{- define "app.conversion-manager.fullname" -}}
{{- if .Values.conversion_manager_service.fullnameOverride -}}
{{- .Values.conversion_manager_service.fullnameOverride | trunc 43 | trimSuffix "-" -}}
{{- else -}}
{{- default "conversion-manager" -}}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "app.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create image name and tag used by the deployment.
*/}}
{{- define "app.image" -}}
{{- $name := .Values.image.repository -}}
{{- if hasKey .Values.image "version" -}}
{{- printf "%s:%s" $name .Values.image.version -}}
{{- else if hasKey .Values.image "tag" -}}
{{- printf "%s:%s" $name .Values.image.tag -}}
{{- else -}}
{{- printf "%s:%s" $name .Chart.AppVersion -}}
{{- end -}}
{{- end -}}

{{/*
Create image name and tag used by the deployment.
*/}}
{{- define "cm.image" -}}
{{- $name := .Values.conversion_manager_service.deployment.image.repository -}}
{{- if hasKey .Values.conversion_manager_service.deployment.image "version" -}}
{{- printf "%s:%s" $name .Values.conversion_manager_service.deployment.image.version -}}
{{- else if hasKey .Values.conversion_manager_service.deployment.image "tag" -}}
{{- printf "%s:%s" $name .Values.conversion_manager_service.deployment.image.tag -}}
{{- else -}}
{{- printf "%s:%s" $name .Values.cmVersion -}}
{{- end -}}
{{- end -}}

{{/*
Common labels
*/}}
{{- define "app.labels" -}}
helm.sh/chart: {{ include "app.chart" . }}
app: {{ include "app.name" . }}
{{ include "app.selectorLabels" . }}
{{- if hasKey .Values.image "version" -}}
app.kubernetes.io/version: {{ .Values.image.version| quote }}
version: {{ .Values.image.version| quote }}
{{- else if hasKey .Values.image "tag" }}
app.kubernetes.io/version: {{ .Values.image.tag| quote }}
version: {{ .Values.image.tag| quote }}
{{- else }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
Conversion-manager labels
*/}}
{{- define "app.conversion-manager.labels" -}}
helm.sh/chart: {{ include "app.chart" . }}
app: {{ include "app.conversion-manager.name" . }}
{{ include "app.conversion-manager.selectorLabels" . }}
{{- if hasKey .Values.conversion_manager_service.deployment.image "version" -}}
app.kubernetes.io/version: {{ .Values.conversion_manager_service.deployment.image.version| quote }}
version: {{ .Values.conversion_manager_service.deployment.image.version| quote }}
{{- else if hasKey .Values.conversion_manager_service.deployment.image "tag" }}
app.kubernetes.io/version: {{ .Values.conversion_manager_service.deployment.image.tag| quote }}
version: {{ .Values.conversion_manager_service.deployment.image.tag| quote }}
{{- else }}
app.kubernetes.io/version: {{ .Values.cmVersion | quote }}
version: {{ .Values.cmVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
Selector labels
*/}}
{{- define "app.selectorLabels" -}}
app.kubernetes.io/name: {{ include "app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/*
Selector labels
*/}}
{{- define "app.conversion-manager.selectorLabels" -}}
app.kubernetes.io/name: {{ include "app.conversion-manager.name" . }}
app.kubernetes.io/instance: {{ include "app.conversion-manager.name" . }}
{{- end -}}

{{/*
Return "true" when the chart should render a CloudNativePG Cluster.
*/}}
{{- define "copia.cnpg.enabled" -}}
{{- if and .Values.cloudnativePG .Values.cloudnativePG.enabled -}}
true
{{- end -}}
{{- end -}}

{{/*
CloudNativePG Cluster object name. DNS label, kept short enough for -rw/-r suffixes.
*/}}
{{- define "copia.cnpg.clusterName" -}}
{{- if and .Values.cloudnativePG .Values.cloudnativePG.clusterName }}
{{- .Values.cloudnativePG.clusterName | trunc 51 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-pg" (include "app.fullname" .) | trunc 51 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{/*
Postgres application owner. Defaults to copia. Reserved CNPG roles are rejected.
*/}}
{{- define "copia.database.user" -}}
{{- $user := "copia" -}}
{{- if and .Values.copia .Values.copia.config .Values.copia.config.database .Values.copia.config.database.USER -}}
{{- $user = .Values.copia.config.database.USER -}}
{{- end -}}
{{- if and (eq "true" (include "copia.cnpg.enabled" .)) (or (eq $user "postgres") (eq $user "streaming_replica")) -}}
{{- fail "cloudnativePG.enabled cannot use database USER postgres or streaming_replica (reserved by CloudNativePG)." -}}
{{- end -}}
{{- $user -}}
{{- end -}}

{{/*
Postgres database name for Copia. Defaults to copia.
*/}}
{{- define "copia.database.name" -}}
{{- if and .Values.copia .Values.copia.config .Values.copia.config.database .Values.copia.config.database.NAME -}}
{{- .Values.copia.config.database.NAME -}}
{{- else -}}
copia
{{- end -}}
{{- end -}}

{{/*
host:port used by Copia and conversion-manager. When CloudNativePG is enabled this
is the Cluster read-write Service. A customer-set HOST/DB_HOST is an error unless
it is empty, a localhost placeholder (chart default), or already the RW Service.
*/}}
{{- define "copia.cnpg.isPlaceholderHost" -}}
{{- $h := . | toString | trim | lower -}}
{{- if or (eq $h "") (eq $h "localhost") (hasPrefix "localhost:" $h) -}}
true
{{- end -}}
{{- end -}}

{{- define "copia.cnpg.validateHosts" -}}
{{- if eq "true" (include "copia.cnpg.enabled" .) -}}
{{- $expected := printf "%s-rw:5432" (include "copia.cnpg.clusterName" .) -}}
{{- $host := "" -}}
{{- if and .Values.copia .Values.copia.config .Values.copia.config.database .Values.copia.config.database.HOST -}}
{{- $host = .Values.copia.config.database.HOST | toString -}}
{{- end -}}
{{- if and $host (ne $host $expected) (ne (include "copia.cnpg.isPlaceholderHost" $host) "true") -}}
{{- fail "cloudnativePG.enabled is true; omit copia.config.database.HOST." -}}
{{- end -}}
{{- $cmHost := "" -}}
{{- $cm := .Values.conversion_manager_service -}}
{{- if and $cm $cm.configmap $cm.configmap.DB_HOST -}}
{{- $cmHost = $cm.configmap.DB_HOST | toString -}}
{{- end -}}
{{- if and $cmHost (ne $cmHost $expected) (ne (include "copia.cnpg.isPlaceholderHost" $cmHost) "true") -}}
{{- fail "cloudnativePG.enabled is true; omit conversion_manager_service.configmap.DB_HOST." -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "copia.database.hostPort" -}}
{{- if eq "true" (include "copia.cnpg.enabled" .) }}
{{- $_ := include "copia.cnpg.validateHosts" . }}
{{- printf "%s-rw:5432" (include "copia.cnpg.clusterName" .) }}
{{- else if and .Values.copia .Values.copia.config .Values.copia.config.database .Values.copia.config.database.HOST }}
{{- .Values.copia.config.database.HOST }}
{{- end }}
{{- end -}}

{{- define "copia.database.host" -}}
{{- $hostPort := include "copia.database.hostPort" . | trim }}
{{- $parts := splitList ":" $hostPort }}
{{- index $parts 0 }}
{{- end -}}

{{- define "copia.database.port" -}}
{{- $hostPort := include "copia.database.hostPort" . | trim }}
{{- $parts := splitList ":" $hostPort }}
{{- if eq (len $parts) 2 }}{{ index $parts 1 }}{{ else }}5432{{ end }}
{{- end -}}

{{/*
Return "true" when an in-chart database is enabled. External HOST is the default.
*/}}
{{- define "copia.database.managed" -}}
{{- if eq "true" (include "copia.cnpg.enabled" .) -}}
true
{{- else if eq "true" (include "copia.rds.enabled" .) -}}
true
{{- else if eq "true" (include "copia.cloudsql.enabled" .) -}}
true
{{- else if eq "true" (include "copia.azuredb.enabled" .) -}}
true
{{- else if and .Values.azureSQL .Values.azureSQL.enabled -}}
true
{{- end -}}
{{- end -}}

{{/*
Return "true" for a host that is empty or a localhost chart placeholder.
*/}}
{{- define "copia.postgresCheck.hasExternalHost" -}}
{{- $host := . | toString | trim -}}
{{- if and $host (ne (include "copia.cnpg.isPlaceholderHost" $host) "true") -}}
true
{{- end -}}
{{- end -}}

{{/*
Pre-install/pre-upgrade postgres login check. Default on for an external host.
Skipped when the chart manages the database or HOST is a localhost placeholder.
*/}}
{{- define "copia.postgresCheck.wanted" -}}
{{- if and .Values.postgresCheck (ne (include "copia.database.managed" .) "true") -}}
true
{{- end -}}
{{- end -}}

{{- define "copia.postgresCheck.copia" -}}
{{- if eq (include "copia.postgresCheck.wanted" .) "true" -}}
{{- $host := "" -}}
{{- if and .Values.copia .Values.copia.config .Values.copia.config.database .Values.copia.config.database.HOST -}}
{{- $host = .Values.copia.config.database.HOST -}}
{{- end -}}
{{- if eq (include "copia.postgresCheck.hasExternalHost" $host) "true" -}}
true
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "copia.postgresCheck.conversionManager" -}}
{{- if eq (include "copia.postgresCheck.wanted" .) "true" -}}
{{- $cm := .Values.conversion_manager_service -}}
{{- if and $cm $cm.enabled $cm.configmap $cm.configmap.DB_HOST -}}
{{- if eq (include "copia.postgresCheck.hasExternalHost" $cm.configmap.DB_HOST) "true" -}}
true
{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "copia.postgresCheck.enabled" -}}
{{- $copia := eq (include "copia.postgresCheck.copia" .) "true" -}}
{{- $cm := eq (include "copia.postgresCheck.conversionManager" .) "true" -}}
{{- if or $copia $cm -}}
true
{{- end -}}
{{- end -}}

{{/*
Return "true" when conversion-manager should get a CNPG Database and role.
*/}}
{{- define "copia.cnpg.conversionManager.enabled" -}}
{{- if eq "true" (include "copia.cnpg.enabled" .) -}}
{{- if and .Values.conversion_manager_service .Values.conversion_manager_service.enabled -}}
true
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
conversion-manager role name. Remaps reserved postgres/streaming_replica names.
*/}}
{{- define "copia.cnpg.conversionManager.user" -}}
{{- $user := "conversion_manager" }}
{{- $cm := .Values.conversion_manager_service }}
{{- if and $cm $cm.configmap $cm.configmap.DB_USER }}
{{- $user = $cm.configmap.DB_USER }}
{{- end }}
{{- if or (eq $user "postgres") (eq $user "streaming_replica") }}
{{- $user = "conversion_manager" }}
{{- end }}
{{- $user }}
{{- end -}}

{{- define "copia.cnpg.conversionManager.database" -}}
{{- $cm := .Values.conversion_manager_service }}
{{- if and $cm $cm.configmap $cm.configmap.DB_NAME }}
{{- $cm.configmap.DB_NAME }}
{{- else }}
conversion_manager
{{- end }}
{{- end -}}

{{/*
Return "true" when the chart should emit AWS RDS Instance CRs (Windsor
database.postgres.driver=rds). Platform installs Crossplane + provider-aws-rds;
the chart creates Instance(s) and opts into app-role (CronJob + RBAC) so
<instance>-app-credentials appear in the release namespace — same split as CNPG
(operator/platform vs chart CR), with the chart supplying grants.

Enable with rds.enabled=true. Legacy aliases still work: database.provider=rds,
database.provider=crossplane, or crossplane.enabled.
Mutually exclusive with cloudnativePG.enabled and cloudsql.enabled.
*/}}
{{- define "copia.rds.requested" -}}
{{- $fromBlock := and .Values.rds .Values.rds.enabled -}}
{{- $fromProvider := and .Values.database (or (eq (.Values.database.provider | default "") "rds") (eq (.Values.database.provider | default "") "crossplane")) -}}
{{- $legacyCrossplane := and .Values.crossplane .Values.crossplane.enabled -}}
{{- if or $fromBlock $fromProvider $legacyCrossplane -}}
true
{{- end -}}
{{- end -}}

{{- define "copia.rds.enabled" -}}
{{- if eq "true" (include "copia.rds.requested" .) -}}
{{- if eq "true" (include "copia.cnpg.enabled" .) -}}
{{- fail "rds (Crossplane AWS RDS) and cloudnativePG cannot both be enabled; pick one database path." -}}
{{- end -}}
{{- if eq "true" (include "copia.cloudsql.requested" .) -}}
{{- fail "rds (Crossplane AWS RDS) and cloudsql cannot both be enabled; pick one database path." -}}
{{- end -}}
true
{{- end -}}
{{- end -}}

{{/* Legacy alias — prefer copia.rds.enabled. */}}
{{- define "copia.crossplane.enabled" -}}
{{- include "copia.rds.enabled" . -}}
{{- end -}}

{{- define "copia.rds.instanceName" -}}
{{- if and .Values.rds .Values.rds.instanceName }}
{{- .Values.rds.instanceName | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-pg" (include "app.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{/*
Windsor app-role publishes <instance>-app-credentials (username + password only).
*/}}
{{- define "copia.rds.appCredentialsSecretName" -}}
{{- if and .Values.rds .Values.rds.appCredentialsSecretName }}
{{- .Values.rds.appCredentialsSecretName }}
{{- else }}
{{- printf "%s-app-credentials" (include "copia.rds.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{/*
Host/port come from Crossplane writeConnectionSecretToRef on the Instance
(Windsor app-credentials Secret does not include endpoint).
*/}}
{{- define "copia.rds.connectionSecretName" -}}
{{- if and .Values.rds .Values.rds.connectionSecretName }}
{{- .Values.rds.connectionSecretName }}
{{- else }}
{{- printf "%s-connection" (include "copia.rds.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.rds.conversionManager.enabled" -}}
{{- if eq "true" (include "copia.rds.enabled" .) -}}
{{- if and .Values.conversion_manager_service .Values.conversion_manager_service.enabled -}}
true
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "copia.rds.conversionManager.instanceName" -}}
{{- if and .Values.rds .Values.rds.conversionManager .Values.rds.conversionManager.instanceName }}
{{- .Values.rds.conversionManager.instanceName | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-cm-pg" (include "app.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.rds.conversionManager.appCredentialsSecretName" -}}
{{- if and .Values.rds .Values.rds.conversionManager .Values.rds.conversionManager.appCredentialsSecretName }}
{{- .Values.rds.conversionManager.appCredentialsSecretName }}
{{- else }}
{{- printf "%s-app-credentials" (include "copia.rds.conversionManager.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.rds.conversionManager.connectionSecretName" -}}
{{- if and .Values.rds .Values.rds.conversionManager .Values.rds.conversionManager.connectionSecretName }}
{{- .Values.rds.conversionManager.connectionSecretName }}
{{- else }}
{{- printf "%s-connection" (include "copia.rds.conversionManager.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.rds.validate" -}}
{{- if eq "true" (include "copia.rds.enabled" .) -}}
{{- $host := "" -}}
{{- if and .Values.copia .Values.copia.config .Values.copia.config.database .Values.copia.config.database.HOST -}}
{{- $host = .Values.copia.config.database.HOST | toString -}}
{{- end -}}
{{- if and $host (ne (include "copia.cnpg.isPlaceholderHost" $host) "true") -}}
{{- fail "rds database provider is enabled; omit copia.config.database.HOST (and PASSWD) — credentials come from Windsor app-role + Instance connection Secrets." -}}
{{- end -}}
{{- $cmHost := "" -}}
{{- $cm := .Values.conversion_manager_service -}}
{{- if and $cm $cm.configmap $cm.configmap.DB_HOST -}}
{{- $cmHost = $cm.configmap.DB_HOST | toString -}}
{{- end -}}
{{- if and $cmHost (ne (include "copia.cnpg.isPlaceholderHost" $cmHost) "true") -}}
{{- fail "rds database provider is enabled; omit conversion_manager_service.configmap.DB_HOST." -}}
{{- end -}}
{{- $region := "" -}}
{{- if and .Values.rds .Values.rds.region -}}
{{- $region = .Values.rds.region | toString -}}
{{- end -}}
{{- if empty $region -}}
{{- fail "rds.region is required." -}}
{{- end -}}
{{- $subnetGroup := "" -}}
{{- if and .Values.rds .Values.rds.dbSubnetGroupName -}}
{{- $subnetGroup = .Values.rds.dbSubnetGroupName | toString -}}
{{- end -}}
{{- if empty $subnetGroup -}}
{{- fail "rds.dbSubnetGroupName is required (platform creates <cluster>-crossplane-rds)." -}}
{{- end -}}
{{- if or (not (hasKey (.Values.rds | default dict) "vpcSecurityGroupIds")) (eq (len (.Values.rds.vpcSecurityGroupIds | default list)) 0) -}}
{{- fail "rds.vpcSecurityGroupIds is required." -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/* Legacy aliases used by older templates/tests. */}}
{{- define "copia.crossplane.conversionManager.enabled" -}}
{{- include "copia.rds.conversionManager.enabled" . -}}
{{- end -}}
{{- define "copia.crossplane.validateHosts" -}}
{{- include "copia.rds.validate" . -}}
{{- end -}}
{{- define "copia.crossplane.validateConversionManager" -}}
{{- include "copia.rds.validate" . -}}
{{- end -}}
{{- define "copia.crossplane.connectionSecretName" -}}
{{- include "copia.rds.connectionSecretName" . -}}
{{- end -}}
{{- define "copia.crossplane.claimName" -}}
{{- include "copia.rds.instanceName" . -}}
{{- end -}}

{{/*
Return "true" when the chart should emit GCP Cloud SQL DatabaseInstance CRs.
Platform installs Crossplane + provider-gcp-sql; the chart creates
DatabaseInstance, Database, and AppRole. Apps wait on
<instance>-app-credentials and <instance>-connection in the release namespace.

Enable with cloudsql.enabled=true. Aliases: database.provider=cloudsql,
gcpCloudSQL.enabled, or cloudSQL.enabled.
Mutually exclusive with cloudnativePG.enabled and rds.enabled.
*/}}
{{- define "copia.cloudsql.requested" -}}
{{- $fromBlock := and .Values.cloudsql .Values.cloudsql.enabled -}}
{{- $fromProvider := and .Values.database (eq (.Values.database.provider | default "") "cloudsql") -}}
{{- $fromGcp := and .Values.gcpCloudSQL .Values.gcpCloudSQL.enabled -}}
{{- $fromCamel := and .Values.cloudSQL .Values.cloudSQL.enabled -}}
{{- if or $fromBlock $fromProvider $fromGcp $fromCamel -}}
true
{{- end -}}
{{- end -}}

{{- define "copia.cloudsql.enabled" -}}
{{- if eq "true" (include "copia.cloudsql.requested" .) -}}
{{- if eq "true" (include "copia.cnpg.enabled" .) -}}
{{- fail "cloudsql (Crossplane GCP Cloud SQL) and cloudnativePG cannot both be enabled; pick one database path." -}}
{{- end -}}
{{- if eq "true" (include "copia.rds.requested" .) -}}
{{- fail "rds (Crossplane AWS RDS) and cloudsql cannot both be enabled; pick one database path." -}}
{{- end -}}
true
{{- end -}}
{{- end -}}

{{- define "copia.cloudsql.instanceName" -}}
{{- if and .Values.cloudsql .Values.cloudsql.instanceName }}
{{- .Values.cloudsql.instanceName | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-pg" (include "app.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.cloudsql.appRoleName" -}}
{{- printf "%s-app" (include "copia.cloudsql.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end -}}

{{- define "copia.cloudsql.appCredentialsSecretName" -}}
{{- if and .Values.cloudsql .Values.cloudsql.appCredentialsSecretName }}
{{- .Values.cloudsql.appCredentialsSecretName }}
{{- else }}
{{- printf "%s-app-credentials" (include "copia.cloudsql.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{/*
Host/port come from DatabaseInstance writeConnectionSecretToRef.
*/}}
{{- define "copia.cloudsql.connectionSecretName" -}}
{{- if and .Values.cloudsql .Values.cloudsql.connectionSecretName }}
{{- .Values.cloudsql.connectionSecretName }}
{{- else }}
{{- printf "%s-connection" (include "copia.cloudsql.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.cloudsql.conversionManager.enabled" -}}
{{- if eq "true" (include "copia.cloudsql.enabled" .) -}}
{{- if and .Values.conversion_manager_service .Values.conversion_manager_service.enabled -}}
true
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "copia.cloudsql.conversionManager.instanceName" -}}
{{- if and .Values.cloudsql .Values.cloudsql.conversionManager .Values.cloudsql.conversionManager.instanceName }}
{{- .Values.cloudsql.conversionManager.instanceName | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-cm-pg" (include "app.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.cloudsql.conversionManager.appRoleName" -}}
{{- printf "%s-app" (include "copia.cloudsql.conversionManager.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end -}}

{{- define "copia.cloudsql.conversionManager.appCredentialsSecretName" -}}
{{- if and .Values.cloudsql .Values.cloudsql.conversionManager .Values.cloudsql.conversionManager.appCredentialsSecretName }}
{{- .Values.cloudsql.conversionManager.appCredentialsSecretName }}
{{- else }}
{{- printf "%s-app-credentials" (include "copia.cloudsql.conversionManager.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.cloudsql.conversionManager.connectionSecretName" -}}
{{- if and .Values.cloudsql .Values.cloudsql.conversionManager .Values.cloudsql.conversionManager.connectionSecretName }}
{{- .Values.cloudsql.conversionManager.connectionSecretName }}
{{- else }}
{{- printf "%s-connection" (include "copia.cloudsql.conversionManager.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.cloudsql.validate" -}}
{{- if eq "true" (include "copia.cloudsql.enabled" .) -}}
{{- $host := "" -}}
{{- if and .Values.copia .Values.copia.config .Values.copia.config.database .Values.copia.config.database.HOST -}}
{{- $host = .Values.copia.config.database.HOST | toString -}}
{{- end -}}
{{- if and $host (ne (include "copia.cnpg.isPlaceholderHost" $host) "true") -}}
{{- fail "cloudsql database provider is enabled; omit copia.config.database.HOST (and PASSWD). Credentials come from app-credentials + connection Secrets." -}}
{{- end -}}
{{- $cmHost := "" -}}
{{- $cm := .Values.conversion_manager_service -}}
{{- if and $cm $cm.configmap $cm.configmap.DB_HOST -}}
{{- $cmHost = $cm.configmap.DB_HOST | toString -}}
{{- end -}}
{{- if and $cmHost (ne (include "copia.cnpg.isPlaceholderHost" $cmHost) "true") -}}
{{- fail "cloudsql database provider is enabled; omit conversion_manager_service.configmap.DB_HOST." -}}
{{- end -}}
{{- $region := "" -}}
{{- if and .Values.cloudsql .Values.cloudsql.region -}}
{{- $region = .Values.cloudsql.region | toString -}}
{{- end -}}
{{- if empty $region -}}
{{- fail "cloudsql.region is required." -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Return "true" when the chart should emit Azure Database for PostgreSQL
Flexible Server CRs (Windsor database.postgres.cloud on platform azure, driver
azuredb). Platform installs Crossplane + provider-azure-dbforpostgresql; the
chart creates FlexibleServer, FlexibleServerDatabase, and AppRole. Apps read
<instance>-app-credentials (endpoint, port, username, password) in the release
namespace.

Enable with azuredb.enabled=true. Alias: database.provider=azuredb.
Mutually exclusive with cloudnativePG.enabled, rds.enabled, and cloudsql.enabled.
*/}}
{{- define "copia.azuredb.requested" -}}
{{- $fromBlock := and .Values.azuredb .Values.azuredb.enabled -}}
{{- $fromProvider := and .Values.database (eq (.Values.database.provider | default "") "azuredb") -}}
{{- if or $fromBlock $fromProvider -}}
true
{{- end -}}
{{- end -}}

{{- define "copia.azuredb.enabled" -}}
{{- if eq "true" (include "copia.azuredb.requested" .) -}}
{{- if eq "true" (include "copia.cnpg.enabled" .) -}}
{{- fail "azuredb (Crossplane Azure Flexible Server) and cloudnativePG cannot both be enabled; pick one database path." -}}
{{- end -}}
{{- if eq "true" (include "copia.rds.requested" .) -}}
{{- fail "azuredb (Crossplane Azure Flexible Server) and rds cannot both be enabled; pick one database path." -}}
{{- end -}}
{{- if eq "true" (include "copia.cloudsql.requested" .) -}}
{{- fail "azuredb (Crossplane Azure Flexible Server) and cloudsql cannot both be enabled; pick one database path." -}}
{{- end -}}
true
{{- end -}}
{{- end -}}

{{- define "copia.azuredb.instanceName" -}}
{{- if and .Values.azuredb .Values.azuredb.instanceName }}
{{- .Values.azuredb.instanceName | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-pg" (include "app.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.azuredb.appRoleName" -}}
{{- printf "%s-app" (include "copia.azuredb.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end -}}

{{/*
AppRole Secret. It carries endpoint and port as well as the login, so it also
serves as the connection Secret: the FlexibleServer's own connection details
are written to system-database by Windsor, outside the release namespace.
*/}}
{{- define "copia.azuredb.appCredentialsSecretName" -}}
{{- if and .Values.azuredb .Values.azuredb.appCredentialsSecretName }}
{{- .Values.azuredb.appCredentialsSecretName }}
{{- else }}
{{- printf "%s-app-credentials" (include "copia.azuredb.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.azuredb.conversionManager.enabled" -}}
{{- if eq "true" (include "copia.azuredb.enabled" .) -}}
{{- if and .Values.conversion_manager_service .Values.conversion_manager_service.enabled -}}
true
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "copia.azuredb.conversionManager.instanceName" -}}
{{- if and .Values.azuredb .Values.azuredb.conversionManager .Values.azuredb.conversionManager.instanceName }}
{{- .Values.azuredb.conversionManager.instanceName | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-cm-pg" (include "app.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.azuredb.conversionManager.appRoleName" -}}
{{- printf "%s-app" (include "copia.azuredb.conversionManager.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end -}}

{{- define "copia.azuredb.conversionManager.appCredentialsSecretName" -}}
{{- if and .Values.azuredb .Values.azuredb.conversionManager .Values.azuredb.conversionManager.appCredentialsSecretName }}
{{- .Values.azuredb.conversionManager.appCredentialsSecretName }}
{{- else }}
{{- printf "%s-app-credentials" (include "copia.azuredb.conversionManager.instanceName" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end -}}

{{- define "copia.azuredb.validate" -}}
{{- if eq "true" (include "copia.azuredb.enabled" .) -}}
{{- $host := "" -}}
{{- if and .Values.copia .Values.copia.config .Values.copia.config.database .Values.copia.config.database.HOST -}}
{{- $host = .Values.copia.config.database.HOST | toString -}}
{{- end -}}
{{- if and $host (ne (include "copia.cnpg.isPlaceholderHost" $host) "true") -}}
{{- fail "azuredb database provider is enabled; omit copia.config.database.HOST (and PASSWD). Credentials come from the app-credentials Secret." -}}
{{- end -}}
{{- $cmHost := "" -}}
{{- $cm := .Values.conversion_manager_service -}}
{{- if and $cm $cm.configmap $cm.configmap.DB_HOST -}}
{{- $cmHost = $cm.configmap.DB_HOST | toString -}}
{{- end -}}
{{- if and $cmHost (ne (include "copia.cnpg.isPlaceholderHost" $cmHost) "true") -}}
{{- fail "azuredb database provider is enabled; omit conversion_manager_service.configmap.DB_HOST." -}}
{{- end -}}
{{- $location := "" -}}
{{- if and .Values.azuredb .Values.azuredb.location -}}
{{- $location = .Values.azuredb.location | toString -}}
{{- end -}}
{{- if empty $location -}}
{{- fail "azuredb.location is required (the region of the cluster's delegated Postgres subnet)." -}}
{{- end -}}
{{- $login := "copiaadmin" -}}
{{- if and .Values.azuredb .Values.azuredb.administratorLogin -}}
{{- $login = .Values.azuredb.administratorLogin | toString -}}
{{- end -}}
{{- if or (has (lower $login) (list "azure_superuser" "azure_pg_admin" "admin" "administrator" "root" "guest" "public")) (hasPrefix "pg_" (lower $login)) -}}
{{- fail (printf "azuredb.administratorLogin %q is reserved by Azure Database for PostgreSQL." $login) -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Windsor AppRole database paths (Cloud SQL, Azure Flexible Server). Both give
the pods an app-credentials Secret and a connection Secret in the release
namespace, so the deployments wire them the same way.
*/}}
{{- define "copia.windsorDb.enabled" -}}
{{- if or (eq "true" (include "copia.cloudsql.enabled" .)) (eq "true" (include "copia.azuredb.enabled" .)) -}}
true
{{- end -}}
{{- end -}}

{{- define "copia.windsorDb.conversionManager.enabled" -}}
{{- if or (eq "true" (include "copia.cloudsql.conversionManager.enabled" .)) (eq "true" (include "copia.azuredb.conversionManager.enabled" .)) -}}
true
{{- end -}}
{{- end -}}

{{- define "copia.windsorDb.validate" -}}
{{- if eq "true" (include "copia.azuredb.enabled" .) -}}
{{- include "copia.azuredb.validate" . -}}
{{- else -}}
{{- include "copia.cloudsql.validate" . -}}
{{- end -}}
{{- end -}}

{{- define "copia.windsorDb.connectionSecretName" -}}
{{- if eq "true" (include "copia.azuredb.enabled" .) -}}
{{- include "copia.azuredb.appCredentialsSecretName" . -}}
{{- else -}}
{{- include "copia.cloudsql.connectionSecretName" . -}}
{{- end -}}
{{- end -}}

{{- define "copia.windsorDb.appCredentialsSecretName" -}}
{{- if eq "true" (include "copia.azuredb.enabled" .) -}}
{{- include "copia.azuredb.appCredentialsSecretName" . -}}
{{- else -}}
{{- include "copia.cloudsql.appCredentialsSecretName" . -}}
{{- end -}}
{{- end -}}

{{- define "copia.windsorDb.conversionManager.connectionSecretName" -}}
{{- if eq "true" (include "copia.azuredb.enabled" .) -}}
{{- include "copia.azuredb.conversionManager.appCredentialsSecretName" . -}}
{{- else -}}
{{- include "copia.cloudsql.conversionManager.connectionSecretName" . -}}
{{- end -}}
{{- end -}}

{{- define "copia.windsorDb.conversionManager.appCredentialsSecretName" -}}
{{- if eq "true" (include "copia.azuredb.enabled" .) -}}
{{- include "copia.azuredb.conversionManager.appCredentialsSecretName" . -}}
{{- else -}}
{{- include "copia.cloudsql.conversionManager.appCredentialsSecretName" . -}}
{{- end -}}
{{- end -}}

{{/*
Secret written by the admin bootstrap Job when adminUser.passwordSecret.enabled.
Keys: username, email, password.
*/}}
{{- define "copia.admin.passwordSecretName" -}}
{{- $configured := "" -}}
{{- if and .Values.adminUser .Values.adminUser.passwordSecret -}}
{{- $configured = .Values.adminUser.passwordSecret.name | default "" -}}
{{- end -}}
{{- if $configured -}}
{{- $configured | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-admin-password" (include "app.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Gitea internal secrets (SECRET_KEY, JWT_SECRET, and the other app.ini keys).
*/}}
{{- define "copia.chartGeneratedSecrets.gitea" -}}
{{- if and .Values.chartGeneratedSecrets .Values.chartGeneratedSecrets.enabled -}}
true
{{- end -}}
{{- end -}}

{{/*
Conversion-manager MANAGEMENT_TOKEN and WORKER_TOKEN.
When conversionManager.enabled is unset, follow chartGeneratedSecrets.enabled.
*/}}
{{- define "copia.chartGeneratedSecrets.conversionManager" -}}
{{- $cm := dict -}}
{{- if and .Values.chartGeneratedSecrets (kindIs "map" .Values.chartGeneratedSecrets.conversionManager) -}}
{{- $cm = .Values.chartGeneratedSecrets.conversionManager -}}
{{- end -}}
{{- if hasKey $cm "enabled" -}}
{{- if index $cm "enabled" -}}
true
{{- end -}}
{{- else if and .Values.chartGeneratedSecrets .Values.chartGeneratedSecrets.enabled -}}
true
{{- end -}}
{{- end -}}

{{/*
Conversion-manager ConfigMap data, with a reachable bind address when Gateway API is on.
*/}}
{{- define "copia.conversionManager.renderedConfig" -}}
{{- $cm := deepCopy (.Values.conversion_manager_service.configmap | default dict) -}}
{{- if .Values.gatewayApi.enabled -}}
{{- $bind := toString ($cm.HOST | default "") -}}
{{- if or (eq $bind "") (eq $bind "localhost") (eq $bind "127.0.0.1") (eq $bind "::1") -}}
{{- $_ := set $cm "HOST" "0.0.0.0" -}}
{{- end -}}
{{- end -}}
{{- toJson $cm -}}
{{- end -}}
