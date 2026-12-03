##
# (c) 2021-2025
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

data "google_client_config" "current" {}

# External Secrets will rely on External Secrets Operator installed in the cluster.
# Google Secret Manager access is granted to the ESO identity, not the application.
locals {
  external_secrets_json = flatten([
    for key, secret in local.secrets_map : [
      for ent, value in tomap(jsondecode(data.google_secret_manager_secret_version.secret[key].secret_data)) : {
        secretKey = "${lower(secret.filtered_key)}_${lower(ent)}"
        remoteRef = {
          key      = secret.secret_name
          property = ent
        }
      }
    ] if startswith(data.google_secret_manager_secret_version.secret[key].secret_data, "{")
  ])
  external_secrets_plain = flatten([
    for key, secret in local.secrets_map : [
      {
        secretKey = secret.filtered_key
        remoteRef = {
          key = secret.secret_name
        }
      }
    ] if !startswith(data.google_secret_manager_secret_version.secret[key].secret_data, "{")
  ])
  external_secrets_data = concat(local.external_secrets_json, local.external_secrets_plain, [
    for entry in try(var.secrets.external_secrets.data[*], []) : {
      secretKey = entry.secret_key
      remoteRef = merge(
        { key = entry.remote_key },
        try(entry.property, null) == null ? {} : { property = entry.property },
        try(entry.version, null) == null ? {} : { version = entry.version },
      )
    } if local.external_secrets_explicit
  ])
  external_secrets_store_kind      = coalesce(try(var.secrets.external_secrets.store_kind, null), "SecretStore")
  external_secrets_service_account = try(var.secrets.external_secrets.service_account_name, null)
  external_secrets_location        = try(var.secrets.external_secrets.location, null)
}

resource "kubernetes_manifest" "external_secret_store" {
  count = local.external_secrets_active && local.external_secrets_create_store ? 1 : 0
  manifest = {
    apiVersion = "external-secrets.io/v1"
    kind       = "SecretStore"
    metadata = {
      name      = "${var.release.name}-external-secret-store"
      namespace = var.create_namespace ? kubernetes_namespace.this[0].metadata.0.name : data.kubernetes_namespace.this[0].metadata.0.name
    }
    spec = {
      provider = {
        gcpsm = merge(
          { projectID = local.external_secrets_explicit ? trimprefix(data.google_project.current.id, "projects/") : data.google_project.current.id },
          local.external_secrets_explicit && local.external_secrets_location != null ? { location = local.external_secrets_location } : {},
          local.external_secrets_explicit ? {} : { location = var.region, secretVersionSelectionPolicy = "LatestOrFetch" },
          local.external_secrets_explicit && local.external_secrets_service_account != null ? {
            auth = {
              workloadIdentity = {
                serviceAccountRef = { name = local.external_secrets_service_account }
              }
            }
          } : {},
        )
      }
    }
  }
}

resource "kubernetes_manifest" "external_secret" {
  count = local.external_secrets_active ? 1 : 0
  manifest = {
    apiVersion = "external-secrets.io/v1"
    kind       = "ExternalSecret"
    metadata = {
      name      = "${var.release.name}-external-secret"
      namespace = var.create_namespace ? kubernetes_namespace.this[0].metadata.0.name : data.kubernetes_namespace.this[0].metadata.0.name
    }
    spec = {
      refreshPolicy   = try(var.secrets.external_secrets.on_change, false) ? "OnChange" : "Periodic"
      refreshInterval = try(var.secrets.external_secrets.refresh_interval, "1h")
      secretStoreRef = {
        kind = local.external_secrets_explicit && !local.external_secrets_create_store ? local.external_secrets_store_kind : "SecretStore"
        name = local.external_secrets_create_store ? kubernetes_manifest.external_secret_store[0].manifest.metadata.name : var.secrets.external_secrets.store_name
      }
      target = {
        name           = "${var.release.name}-external-secret"
        creationPolicy = "Owner"
        deletionPolicy = "Retain"
      }
      data = local.external_secrets_data
    }
  }
}