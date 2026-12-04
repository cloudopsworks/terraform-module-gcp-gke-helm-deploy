mock_provider "google" {
  mock_data "google_project" {
    defaults = { id = "projects/test-project" }
  }
  # The template naming locals derive the region code from the provider's region.
  mock_data "google_client_config" {
    defaults = { region = "us-central1" }
  }
  mock_data "google_secret_manager_secrets" {
    defaults = {
      # OpenTofu checks the complete Google provider object type.
      secrets = [{
        annotations           = {}
        create_time           = ""
        deletion_policy       = ""
        deletion_protection   = false
        effective_annotations = {}
        effective_labels      = {}
        expire_time           = ""
        labels                = {}
        name                  = "projects/123/secrets/app-prod-password"
        project               = "123"
        replication           = []
        rotation              = []
        secret_id             = "app-prod-password"
        tags                  = {}
        terraform_labels      = {}
        topics                = []
        ttl                   = ""
        version_aliases       = {}
        version_destroy_ttl   = ""
      }]
    }
  }
  mock_data "google_secret_manager_secret_version" {
    defaults = { secret_data = "synthetic-fixture" }
  }
}
mock_provider "google-beta" {}
mock_provider "kubernetes" {
  mock_resource "kubernetes_manifest" {
    defaults = { object = { metadata = { name = "fixture-object-name" } } }
  }
}
mock_provider "helm" {}

variables {
  org              = { organization_name = "example", organization_unit = "test", environment_name = "dev", environment_type = "test" }
  region           = "us-central1"
  namespace        = "example"
  release          = { name = "example" }
  create_namespace = true
  values_file      = "tests/helm-values.yaml"
}

run "explicit_mappings_with_existing_cluster_store" {
  command = plan
  variables {
    secrets = {
      external_secrets = {
        enabled    = true
        store_name = "shared-gcpsm"
        store_kind = "ClusterSecretStore"
        data = [
          { secret_key = "TOKEN", remote_key = "app-prod-token" },
          { secret_key = "DB_PASSWORD", remote_key = "app-prod-database", property = "password", version = "7" },
        ]
      }
    }
  }
  assert {
    condition     = length(data.google_secret_manager_secrets.secrets) == 0 && length(data.google_secret_manager_secret_version.secret) == 0 && length(kubernetes_secret.secrets) == 0
    error_message = "Explicit ESO references must not discover or read secret values or create a Terraform-managed Kubernetes Secret."
  }
  assert {
    condition     = length(kubernetes_manifest.external_secret_store) == 0 && kubernetes_manifest.external_secret[0].manifest.spec.secretStoreRef.name == "shared-gcpsm" && kubernetes_manifest.external_secret[0].manifest.spec.secretStoreRef.kind == "ClusterSecretStore"
    error_message = "The ExternalSecret must reference the existing named cluster store."
  }
  assert {
    condition = (
      kubernetes_manifest.external_secret[0].manifest.apiVersion == "external-secrets.io/v1" &&
      kubernetes_manifest.external_secret[0].manifest.spec.target.name == "example-external-secret" &&
      kubernetes_manifest.external_secret[0].manifest.spec.data[0].secretKey == "TOKEN" &&
      kubernetes_manifest.external_secret[0].manifest.spec.data[0].remoteRef.key == "app-prod-token" &&
      !can(kubernetes_manifest.external_secret[0].manifest.spec.data[0].remoteRef.property) &&
      !can(kubernetes_manifest.external_secret[0].manifest.spec.data[0].remoteRef.version) &&
      kubernetes_manifest.external_secret[0].manifest.spec.data[1].remoteRef.property == "password" &&
      kubernetes_manifest.external_secret[0].manifest.spec.data[1].remoteRef.version == "7" &&
      local.secrets_overrides["injectEnvFrom[0].secretRef.name"] == "example-external-secret"
    )
    error_message = "ESO field mapping, optional fields, or Helm Secret injection are incorrect."
  }
}

run "created_global_store_uses_gke_workload_identity" {
  command = plan
  variables {
    secrets = {
      external_secrets = {
        enabled              = true
        create_store         = true
        service_account_name = "gke-secrets"
        data                 = [{ secret_key = "TOKEN", remote_key = "app-prod-token" }]
      }
    }
  }
  assert {
    condition = (
      kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.projectID == "test-project" &&
      kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.auth.workloadIdentity.serviceAccountRef.name == "gke-secrets" &&
      !can(kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.location) &&
      !can(kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.secretVersionSelectionPolicy)
    )
    error_message = "A global SecretStore must use the short project ID and selected GKE service account without regional endpoint or legacy version fallback."
  }
}

run "created_regional_store_uses_controller_identity_by_default" {
  command = plan
  variables {
    secrets = {
      external_secrets = {
        enabled      = true
        create_store = true
        location     = "us-east1"
        data         = [{ secret_key = "TOKEN", remote_key = "app-prod-token" }]
      }
    }
  }
  assert {
    condition     = kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.location == "us-east1" && !can(kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.auth)
    error_message = "Regional Secret Manager location must be opt-in and default to ESO controller credentials."
  }
}

run "legacy_operator_qualified_filter" {
  command = plan
  variables {
    secrets = {
      secrets_path_filter = ["projects/123/secrets/app-prod-"]
      external_secrets    = { enabled = true, create_store = true }
    }
  }
  assert {
    condition = (
      data.google_secret_manager_secrets.secrets["projects/123/secrets/app-prod-"].filter == "name:projects/123/secrets/app-prod-" &&
      data.google_secret_manager_secret_version.secret["projects/123/secrets/app-prod-password"].secret == "projects/123/secrets/app-prod-password" &&
      length(kubernetes_secret.secrets) == 0 &&
      kubernetes_manifest.external_secret[0].manifest.spec.data[0].remoteRef.key == "projects/123/secrets/app-prod-password" &&
      kubernetes_manifest.external_secret[0].manifest.spec.data[0].secretKey == "password"
    )
    error_message = "The qualified legacy filter must retain the same filter, payload selection, remoteRef, and generated key."
  }
  assert {
    condition = (
      kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.projectID == "projects/test-project" &&
      kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.location == "us-central1" &&
      kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.secretVersionSelectionPolicy == "LatestOrFetch" &&
      !can(kubernetes_manifest.external_secret_store[0].manifest.spec.provider.gcpsm.auth)
    )
    error_message = "Explicit-mode SecretStore fixes must not modify existing legacy manifests."
  }
}

run "legacy_operator_short_filter" {
  command = plan
  variables {
    secrets = {
      secrets_path_filter = ["app-prod-"]
      external_secrets    = { enabled = true, create_store = true }
    }
  }
  assert {
    condition = (
      data.google_secret_manager_secrets.secrets["app-prod-"].filter == "name:app-prod-" &&
      data.google_secret_manager_secret_version.secret["projects/123/secrets/app-prod-password"].secret == "projects/123/secrets/app-prod-password" &&
      kubernetes_manifest.external_secret[0].manifest.spec.data[0].remoteRef.key == "projects/123/secrets/app-prod-password" &&
      kubernetes_manifest.external_secret[0].manifest.spec.data[0].secretKey == "projects|123|secrets|password"
    )
    error_message = "Use the same legacy mapping for a short filter matched against the provider's fully qualified result."
  }
}

run "legacy_direct_qualified_filter" {
  command = plan
  variables {
    secrets = { secrets_path_filter = ["projects/123/secrets/app-prod-"] }
  }
  assert {
    condition = (
      length(kubernetes_secret.secrets) == 1 &&
      length(kubernetes_manifest.external_secret) == 0 &&
      nonsensitive(kubernetes_secret.secrets[0].data["password"]) == "synthetic-fixture"
    )
    error_message = "The qualified legacy filter must populate the same Kubernetes Secret key and value as before."
  }
}

run "legacy_direct_short_filter" {
  command = plan
  variables {
    secrets = { secrets_path_filter = ["app-prod-"] }
  }
  assert {
    condition = (
      length(kubernetes_secret.secrets) == 1 &&
      length(kubernetes_manifest.external_secret) == 0 &&
      nonsensitive(kubernetes_secret.secrets[0].data["projects|123|secrets|password"]) == "synthetic-fixture"
    )
    error_message = "The short legacy filter must populate the same Kubernetes Secret key and value as before."
  }
}

run "reject_mixed_discovery_and_explicit_mappings" {
  command = plan
  variables {
    secrets = {
      secrets_path_filter = ["app-prod-"]
      external_secrets    = { enabled = true, create_store = true, data = [{ secret_key = "TOKEN", remote_key = "app-prod-token" }] }
    }
  }
  expect_failures = [var.secrets]
}

run "reject_missing_store_name" {
  command = plan
  variables {
    secrets = { external_secrets = { enabled = true, data = [{ secret_key = "TOKEN", remote_key = "app-prod-token" }] } }
  }
  expect_failures = [var.secrets]
}

run "reject_qualified_remote_key" {
  command = plan
  variables {
    secrets = {
      external_secrets = {
        enabled      = true
        create_store = true
        data         = [{ secret_key = "TOKEN", remote_key = "projects/test-project/secrets/app-prod-token" }]
      }
    }
  }
  expect_failures = [var.secrets]
}

run "reject_duplicate_secret_keys" {
  command = plan
  variables {
    secrets = {
      external_secrets = {
        enabled      = true
        create_store = true
        data = [
          { secret_key = "TOKEN", remote_key = "app-prod-token" },
          { secret_key = "TOKEN", remote_key = "app-dev-token" },
        ]
      }
    }
  }
  expect_failures = [var.secrets]
}
