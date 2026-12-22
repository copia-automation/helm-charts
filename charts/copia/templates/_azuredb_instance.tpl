{{/*
Emit FlexibleServer + FlexibleServerDatabase + AppRole for one Azure Database
for PostgreSQL Flexible Server.

Expects dict:
  root                     - chart context
  instanceName             - FlexibleServer CR name (also the Azure server name)
  databaseName             - Postgres database name (crossplane.io/external-name)
  appRoleName              - scoped Postgres application role
  appCredentialsSecretName - AppRole Secret (endpoint, port, username, password)
  skuName                  - Flexible Server SKU
  storageMb                - storage size in MB
  labels                   - optional label helper output string
*/}}
{{- define "copia.azuredb.instanceResources" -}}
{{- $root := .root -}}
{{- $instance := .instanceName -}}
{{- $db := .databaseName -}}
{{- $az := $root.Values.azuredb | default dict -}}
{{- $version := $az.version | default "16" -}}
{{- $login := $az.administratorLogin | default "copiaadmin" -}}
{{- $deletionPolicy := $az.deletionPolicy | default "Delete" -}}
{{- $labels := .labels | default (include "app.labels" $root) -}}
---
# Platform installs Crossplane + provider-azure-dbforpostgresql; this chart
# defines the server. Windsor admission fills in resourceGroupName,
# delegatedSubnetId, privateDnsZoneId, tags, and (with database.postgres.cloud.
# encryption) the customer-managed key. Windsor's WatchOperation turns the admin
# Secret below into the ClusterProviderConfig the AppRole uses.
apiVersion: dbforpostgresql.azure.upbound.io/v1beta1
kind: FlexibleServer
metadata:
  name: {{ $instance }}
  labels:
    copia.io/helm-release: {{ $root.Release.Name }}
    {{- $labels | nindent 4 }}
  {{- if $az.keepOnDelete }}
  annotations:
    helm.sh/resource-policy: keep
  {{- end }}
spec:
  deletionPolicy: {{ $deletionPolicy }}
  forProvider:
    # Must match the region of the delegated Postgres subnet.
    location: {{ $az.location | quote }}
    version: {{ $version | quote }}
    skuName: {{ .skuName | quote }}
    storageMb: {{ .storageMb }}
    {{- if $az.zone }}
    zone: {{ $az.zone | quote }}
    {{- end }}
    {{- if $az.backupRetentionDays }}
    backupRetentionDays: {{ $az.backupRetentionDays }}
    {{- end }}
    administratorLogin: {{ $login | quote }}
    autoGeneratePassword: true
    administratorPasswordSecretRef:
      # Name and namespace are the Windsor contract: <server>-admin-credentials
      # in system-database.
      name: {{ printf "%s-admin-credentials" $instance }}
      namespace: system-database
      key: password
    publicNetworkAccessEnabled: false
---
# Flexible Server has no database name field: the Postgres name is the external
# name, metadata.name stays a DNS-1123 label. Orphan, because deleting the server
# deletes its databases.
apiVersion: dbforpostgresql.azure.upbound.io/v1beta1
kind: FlexibleServerDatabase
metadata:
  name: {{ printf "%s-db" $instance | trunc 63 | trimSuffix "-" }}
  labels:
    copia.io/helm-release: {{ $root.Release.Name }}
    {{- $labels | nindent 4 }}
  annotations:
    crossplane.io/external-name: {{ $db | quote }}
    {{- if $az.keepOnDelete }}
    helm.sh/resource-policy: keep
    {{- end }}
spec:
  deletionPolicy: Orphan
  forProvider:
    serverIdRef:
      name: {{ $instance }}
---
# Windsor composes a scoped Role and Grants, then writes endpoint, port,
# username, and password to the requested Secret in this namespace.
apiVersion: database.windsorcli.dev/v1alpha1
kind: AppRole
metadata:
  name: {{ .appRoleName }}
  namespace: {{ $root.Release.Namespace }}
  labels:
    copia.io/helm-release: {{ $root.Release.Name }}
    {{- $labels | nindent 4 }}
  {{- if $az.keepOnDelete }}
  annotations:
    helm.sh/resource-policy: keep
  {{- end }}
spec:
  instanceName: {{ $instance }}
  databaseName: {{ $db | quote }}
  secretName: {{ .appCredentialsSecretName }}
{{- end }}
