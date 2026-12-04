##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

# namespace: "apps"                       # (Required) Kubernetes namespace for the Helm release and every supporting object.
variable "namespace" {
  description = "(Required) Kubernetes namespace for the Helm release and every supporting object."
  type        = string
}

# region: "us-central1"                   # (Required) GCP region of the GKE cluster. Used as the Secret Manager location of a SecretStore created in legacy discovery mode.
variable "region" {
  description = "(Required) GCP region of the GKE cluster. Used as the Secret Manager location of a SecretStore created in legacy discovery mode."
  type        = string
}

## Helm release metadata. The release name also prefixes every Kubernetes object the module creates.
#
# release:                                # (Required) Helm release metadata. The variable defaults to {}, but name must be set.
#   name: "my-app"                        # (Required) Helm release name, also used for app.kubernetes.io/name labels.
#   version: "1.0.0"                      # (Optional) Application version for labels; used as the chart version when source.version is empty. Default: "".
#   source:                               # (Optional) Repository chart source metadata. Default: {}.
#     version: "1.2.3"                    # (Optional) Chart version for repository charts; takes precedence over release.version. Ignored for OCI repositories. Default: "".
variable "release" {
  description = "(Required) Helm release metadata object; release.name must be set. Default: {}."
  type        = any
  default     = {}
}

## Chart source. Set helm_repo_url and helm_chart_name to install a repository chart (HTTPS or OCI).
# Leave helm_repo_url empty to install a local chart from helm_chart_path,
# or from absolute_path/helm/charts when helm_chart_path is empty too.
#
# helm_repo_url: "oci://us-docker.pkg.dev/my-project/charts" # (Optional) Helm repository URL, HTTPS or oci://. Default: "" (local chart).
variable "helm_repo_url" {
  description = "(Optional) Helm repository URL (HTTPS or oci://). Empty installs a local chart. Default: \"\"."
  type        = string
  default     = ""
}

# helm_chart_name: "my-app"               # (Optional) Chart name in the repository; used only when helm_repo_url is set. Default: "".
variable "helm_chart_name" {
  description = "(Optional) Chart name in the repository; used only when helm_repo_url is set. Default: \"\"."
  type        = string
  default     = ""
}

# helm_chart_path: "./charts/my-app"      # (Optional) Local chart path used when helm_repo_url is empty. Default: "" (absolute_path/helm/charts).
variable "helm_chart_path" {
  description = "(Optional) Local chart path used when helm_repo_url is empty. Default: \"\" (absolute_path/helm/charts)."
  type        = string
  default     = ""
}

## Values file. Repository charts read absolute_path/values_file,
# while local charts read values_file exactly as given.
#
# values_file: "values.yaml"              # (Required) Helm values file path.
variable "values_file" {
  description = "(Required) Helm values file path. Repository charts read absolute_path/values_file; local charts read it as given."
  type        = string
}

# absolute_path: "."                      # (Optional) Base directory for the values file, the values/ folder and the default local chart. Default: ".".
variable "absolute_path" {
  description = "(Optional) Base directory for the values file, the values/ folder and the default local chart. Default: \".\"."
  type        = string
  default     = "."
}

## Extra Helm values, sent as string set entries and merged with the overrides
# the module generates for injected environment, ConfigMap and Secret mounts.
# Generated keys win when the same key is set in both.
#
# values_overrides:                       # (Optional) Map of Helm value paths to string values. Default: {}.
#   image.tag: "1.0.0"
#   replicaCount: "2"
variable "values_overrides" {
  description = "(Optional) Map of Helm value paths to string values, applied as set entries. Default: {}."
  type        = any
  default     = {}
}

## Namespace management. When create_namespace is false the namespace must already exist.
#
# create_namespace: false                 # (Optional) Create the namespace, then label it with the release name and version. Default: false.
variable "create_namespace" {
  description = "(Optional) Create the namespace, then label it with the release name and version. Default: false."
  type        = bool
  default     = false
}

# namespace_annotations:                  # (Optional) Annotations applied to the namespace when create_namespace is true. Default: {}.
#   owner: "platform-team"
variable "namespace_annotations" {
  description = "(Optional) Annotations applied to the namespace when create_namespace is true. Default: {}."
  type        = any
  default     = {}
}

## File injection. Files are read from absolute_path/values/files_path and mounted in the pod
# through the chart's injectedVolumes and injectedVolumeMounts values.
# Files named .empty or .placeholder are skipped. Keep at least one real file in each enabled folder,
# because the pod mount is injected even when the ConfigMap or Secret is not created.
# The ConfigMap takes the first volume slot when both are enabled.
#
# config_map:                             # (Optional) ConfigMap built from plain files. Default: {}.
#   enabled: false                        # (Optional) Create the <release>-injected-cm ConfigMap. Default: false.
#   files_path: "config"                  # (Optional) Folder below absolute_path/values that holds the files. Default: "" (the values folder).
#   mount_point: "/app/config"            # (Optional) Container mount path. With enabled: true the volume is injected even if no files exist. Default: "".
variable "config_map" {
  description = "(Optional) ConfigMap built from plain files under absolute_path/values and mounted in the pod. Default: {}."
  type        = any
  default     = {}
}

# secret_files:                           # (Optional) Secret built from template files rendered with values pulled by secrets.secrets_path_filter. Default: {}.
#   enabled: false                        # (Optional) Create the <release>-injected-secret-files Secret. Default: false.
#   files_path: "secrets"                 # (Optional) Folder below absolute_path/values that holds the templates. Default: "" (the values folder).
#   mount_point: "/app/secrets"           # (Optional) Container mount path. With enabled: true the volume is injected even if no files exist. Default: "".
variable "secret_files" {
  description = "(Optional) Secret built from template files rendered with values pulled by secrets.secrets_path_filter, mounted in the pod. Default: {}."
  type        = any
  default     = {}
}

## Secrets injected as environment variables through the chart's injectEnvFrom value.
# Pick one mode, and never combine external_secrets.data with secrets_path_filter.
# * Explicit ESO mappings (recommended) name Google Secret Manager secrets, and Terraform never reads their payloads.
# * Legacy discovery reads every secret matching secrets_path_filter into Terraform state,
# then writes a Kubernetes Secret, or an ExternalSecret when external_secrets.enabled is true.
# External Secrets Operator and its external-secrets.io/v1 CRDs must be installed before planning.
#
# secrets:                                # (Optional) Secret injection settings. Default: {}.
#   secrets_path_filter: []               # (Optional) Legacy Google Secret Manager name filters, queried as name:<filter>. Payloads land in state. Default: [].
#   external_secrets:                     # (Optional) External Secrets Operator settings. Default: {}.
#     enabled: true                       # (Optional) Sync secrets through ESO instead of a Terraform-managed Secret. Default: false.
#     create_store: false                 # (Optional) Create the namespaced <release>-external-secret-store SecretStore. Default: false.
#     store_name: "shared-gcpsm"          # (Optional) Existing store name; required when create_store is false.
#     store_kind: "ClusterSecretStore"    # (Optional) Existing store kind, SecretStore | ClusterSecretStore. Explicit mode only. Default: SecretStore.
#     service_account_name: "eso-gsm"     # (Optional) Workload Identity service account in the namespace, used by a created store. Explicit mode only. Default: ESO controller identity.
#     location: "us-central1"             # (Optional) Regional Secret Manager location for a created store. Explicit mode only. Default: global Secret Manager.
#     refresh_interval: "1h"              # (Optional) ExternalSecret refresh interval for the Periodic policy. Default: "1h".
#     on_change: false                    # (Optional) Use the OnChange refresh policy instead of Periodic. Default: false.
#
##     Explicit name-based mappings. Setting data with enabled: true selects explicit mode.
#
#     data:                               # (Optional) Nonempty list of mappings with unique secret_key values. Default: unset (legacy mode).
#       - secret_key: "DB_PASSWORD"       # (Required) Key in the synced Kubernetes Secret. Pattern: [a-zA-Z0-9._-]{1,253}.
#         remote_key: "payments-prod-database" # (Required) Short Google Secret Manager secret ID, not a resource path. Pattern: [a-zA-Z0-9_-]{1,255}.
#         property: "password"            # (Optional) JSON field to extract; omit to sync the whole payload.
#         version: "7"                    # (Optional) Secret version number or alias. Default: latest.
variable "secrets" {
  description = "(Optional) Google Secret Manager discovery filters or explicit External Secrets Operator references. Default: {}."
  type        = any
  default     = {}

  validation {
    condition = !try(var.secrets.external_secrets.enabled && var.secrets.external_secrets.data != null, false) ? true : try(
      can(var.secrets.external_secrets.data[0]) &&
      length(try(var.secrets.secrets_path_filter, [])) == 0 &&
      length(distinct([for entry in var.secrets.external_secrets.data : entry.secret_key])) == length(var.secrets.external_secrets.data) &&
      alltrue([
        for entry in var.secrets.external_secrets.data :
        can(regex("^[a-zA-Z0-9._-]{1,253}$", entry.secret_key)) &&
        can(regex("^[a-zA-Z0-9_-]{1,255}$", entry.remote_key)) &&
        (try(entry.property, null) == null ? true : trimspace(entry.property) != "") &&
        (try(entry.version, null) == null ? true : trimspace(entry.version) != "")
      ]),
      false
    )
    error_message = "secrets.external_secrets.data must be a nonempty list of unique secret_key and short Google Secret Manager remote_key mappings when enabled, without secrets_path_filter. Optional property and version must be nonempty if specified."
  }

  validation {
    condition = !try(var.secrets.external_secrets.enabled && var.secrets.external_secrets.data != null, false) ? true : (
      try(var.secrets.external_secrets.create_store, false) ||
      try(
        trimspace(var.secrets.external_secrets.store_name) != "" &&
        contains(["SecretStore", "ClusterSecretStore"], coalesce(try(var.secrets.external_secrets.store_kind, null), "SecretStore")),
        false
      )
    )
    error_message = "When External Secrets Operator is enabled with explicit data, set create_store = true or provide an existing store_name and an optional store_kind of SecretStore or ClusterSecretStore."
  }
}
