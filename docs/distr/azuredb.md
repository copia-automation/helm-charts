# Azure Database for PostgreSQL via Crossplane

This guide covers provisioning Copia's Postgres on **Azure Database for
PostgreSQL Flexible Server**. The chart emits a `dbforpostgresql.azure.upbound.io`
**FlexibleServer** and **FlexibleServerDatabase**, plus a
`database.windsorcli.dev` **AppRole**. It does **not** install Crossplane, the
Azure provider, or the Windsor database components.

If you already created a Flexible Server (Terraform, portal, another chart), do
not follow this guide. Leave `azuredb.enabled` false and set
`copia.config.database.HOST` like any other existing Postgres.

For local/docker, keep using CloudNativePG (`cloudnativePG.enabled`).

## Prerequisites

Enable Windsor cloud Postgres on an Azure context. The driver defaults to
`azuredb` on `platform: azure`:

```yaml
database:
  postgres:
    cloud:
      enabled: true
```

Windsor then creates the Postgres resource group, private DNS zone, network
security group and Crossplane workload identity, and installs Crossplane,
`provider-azure-dbforpostgresql`, the `AppRole` API, admission policies, and the
database credential controllers. Windsor turns the server's admin Secret into the
connection the `AppRole` uses, and the chart's `AppRole` writes
`<instance>-app-credentials` (endpoint, port, username, password) in the release
namespace.

## Customer values

Enable Azure DB and **omit** `HOST` / `PASSWD` (and CM `DB_HOST` / `DB_PASSWORD`).
Supply the location and server sizing. Windsor admission injects the resource
group, delegated subnet, private DNS zone, and tags:

```yaml
azuredb:
  enabled: true
  # Must match the region of the cluster's delegated Postgres subnet.
  location: eastus
  skuName: GP_Standard_D2s_v3
  storageMb: 65536
  # Second Flexible Server when conversion-manager is enabled. Its sizing does
  # not follow skuName/storageMb above, so set it too:
  conversionManager:
    skuName: GP_Standard_D2s_v3
    storageMb: 32768
conversion_manager_service:
  enabled: true
  configmap:
    DB_NAME: conversion_manager
    # omit DB_HOST / DB_USER. Filled at runtime from Secrets.
adminUser:
  create: true
  username: admin
  email: admin@example.com
  password: 'test-admin-password'
copia:
  config:
    database:
      SSL_MODE: require
      # omit HOST and PASSWD
```

The chart defaults are small (`B_Standard_B1ms`, 32 GiB, Postgres 16). Some
subscriptions refuse Burstable SKUs, and the `FlexibleServer` then fails to
reconcile with `SkuNotAvailable`. Pick a SKU your subscription allows in your
region, for example General Purpose `GP_Standard_D2s_v3`. To list them, run
`az postgres flexible-server list-skus --location <location>`.

`azuredb.conversionManager.skuName` and `azuredb.conversionManager.storageMb`
are separate values with their own defaults (`B_Standard_B1ms`, 32 GiB). They
do not inherit `azuredb.skuName` / `azuredb.storageMb`. When you override the
Copia server's SKU and enable conversion-manager, set them too.

Do **not** enable `cloudnativePG`, `rds`, or `cloudsql` at the same time.

`instanceName` defaults to `<release-fullname>-pg` and is also the Azure server
name, which must be unique across Azure. Set it when several clusters share a
release name.

## Encryption at rest

Flexible Server storage is always encrypted. The chart never sets a key.
Configure a customer-managed key in the Windsor context; admission fills in
`identity` and `customerManagedKey` on every `FlexibleServer` the chart creates.

```yaml
database:
  postgres:
    cloud:
      encryption:
        managed: true
        # key_id: https://my-vault.vault.azure.net/keys/my-key/0123456789abcdef
```

See [Windsor Azure Database for PostgreSQL](https://github.com/windsorcli/core/blob/main/docs/guides/database/azuredb.md).

## How the chart behaves

1. Helm applies one `FlexibleServer`, `FlexibleServerDatabase`, and namespaced
   `AppRole` for Copia, plus a second set when conversion-manager is enabled.
2. Crossplane generates the admin password into
   `<instance>-admin-credentials` in `system-database`. Windsor builds the server
   connection from it.
3. Each `AppRole` creates a scoped login and `<instance>-app-credentials` in the
   release namespace, with endpoint and port as well as the login.
4. Deployment init waits until that Secret exists, then `pg_isready` with the app
   user. `render-app-ini` / CM entrypoint fill HOST/USER/PASSWD from it.
5. Admin bootstrap Job uses the same Secret (60m deadline, as for RDS and
   Cloud SQL).

## Deletion

Deleting a `FlexibleServer` deletes the server and its databases
(`deletionPolicy: Delete`, the default). Flexible Server has no deletion
protection field, so set `azuredb.deletionPolicy: Orphan` and
`azuredb.keepOnDelete: true` to keep the data when the release is removed.

## Smoke test

`values.base.yaml` keeps the `__DISTR_REGISTRY__` image placeholders that Distr
fills in, so a direct Helm install must set real repositories and a pull Secret.
Replace the `<registry>`, `<registry-user>`, and `<registry-password>`
placeholders with your own values:

```bash
kubectl create namespace crossplane-poc
kubectl create secret docker-registry copia-registry -n crossplane-poc \
  --docker-server=<registry> \
  --docker-username=<registry-user> \
  --docker-password=<registry-password>
```

Then install. Clearing `copia.config.conversion_manager.MANAGEMENT_TOKEN` lets
Copia and Conversion Manager share the chart-generated token:

```bash
helm upgrade --install copia-poc ./charts/copia -n crossplane-poc --create-namespace \
  --timeout 60m \
  --values charts/copia/distr/values.base.yaml \
  --set image.repository=<registry>/copia-web-app-selfhosted-releases \
  --set 'imagePullSecrets[0].name=copia-registry' \
  --set conversion_manager_service.deployment.image.repository=<registry>/conversion-manager \
  --set 'conversion_manager_service.deployment.imagePullSecrets[0].name=copia-registry' \
  --set azuredb.enabled=true \
  --set azuredb.location=eastus \
  --set azuredb.skuName=GP_Standard_D2s_v3 \
  --set azuredb.conversionManager.skuName=GP_Standard_D2s_v3 \
  --set conversion_manager_service.enabled=true \
  --set conversion_manager_service.configmap.DB_HOST= \
  --set chartGeneratedSecrets.enabled=true \
  --set chartGeneratedSecrets.conversionManager.enabled=true \
  --set copia.config.conversion_manager.MANAGEMENT_TOKEN= \
  --set adminUser.create=true \
  --set adminUser.password='test-admin-password' \
  --set copia.config.database.HOST= \
  --set ghcrCheck=false
```

Verify:

```bash
kubectl get flexibleserver.dbforpostgresql.azure.upbound.io
kubectl get approle -n crossplane-poc
kubectl get secret -n crossplane-poc | grep app-credentials
kubectl logs -n crossplane-poc -l app.kubernetes.io/name=copia -c copia-wait-db
```

## Cleanup

Before uninstalling, record this install's server names. They are
`azuredb.instanceName` (default `<release-fullname>-pg`) and
`azuredb.conversionManager.instanceName` (default `<release-fullname>-cm-pg`):

```bash
helm get manifest copia-poc -n crossplane-poc | grep -A2 'kind: FlexibleServer$'
helm uninstall copia-poc -n crossplane-poc
```

With the default `deletionPolicy: Delete`, the uninstall removes the
`FlexibleServer` objects. `FlexibleServer` is cluster-scoped, so do not delete by
the `copia.io/helm-release` label or pick names from a cluster-wide listing:
another namespace can use the same release name. If a server is left behind,
delete it by a name recorded above:

```bash
kubectl delete flexibleserver.dbforpostgresql.azure.upbound.io <server-name>
```
