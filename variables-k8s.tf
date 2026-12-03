##
# (c) 2021-2025
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

variable "namespace" {
  description = "Namespace for the resources"
  type        = string
}

# variable "repository_owner" {
#   description = "Owner of the repository"
#   type        = string
# }

variable "release" {
  description = "Release configuration"
  type        = any
  default     = {}
}
# variable "cluster_name" {
#   description = "Name of the EKS cluster"
#   type        = string
# }

variable "helm_repo_url" {
  description = "URL of the Helm repository"
  type        = string
  default     = ""
}

variable "helm_chart_name" {
  description = "Name of the Helm chart"
  type        = string
  default     = ""
}

variable "helm_chart_path" {
  description = "Path to the Helm chart"
  type        = string
  default     = ""
}

variable "values_file" {
  description = "Path to the values file"
  type        = string
}

variable "values_overrides" {
  description = "Values to be passed to the Helm chart"
  type        = any
  default     = {}
}

variable "absolute_path" {
  description = "Absolute path of the current directory"
  type        = string
  default     = "."
}

variable "config_map" {
  description = "ConfigMap to be created"
  type        = any
  default     = {}
}

variable "secret_files" {
  description = "Secret files to be injected into a folder alongside with 'secrets' variable templating"
  type        = any
  default     = {}
}

variable "secrets" {
  description = "Google Secret Manager discovery filters or explicit External Secrets Operator references"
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

variable "create_namespace" {
  description = "Create the namespace if it does not exist"
  type        = bool
  default     = false
}

variable "namespace_annotations" {
  description = "Annotations for the namespace"
  type        = any
  default     = {}
}

variable "region" {
  description = "Region location for the resources"
  type        = string
}