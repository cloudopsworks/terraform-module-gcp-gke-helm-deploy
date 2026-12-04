## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.7 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 7.0 |
| <a name="requirement_google-beta"></a> [google-beta](#requirement\_google-beta) | ~> 7.0 |
| <a name="requirement_helm"></a> [helm](#requirement\_helm) | ~> 3.0 |
| <a name="requirement_kubernetes"></a> [kubernetes](#requirement\_kubernetes) | ~> 2.38 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_google"></a> [google](#provider\_google) | ~> 7.0 |
| <a name="provider_helm"></a> [helm](#provider\_helm) | ~> 3.0 |
| <a name="provider_kubernetes"></a> [kubernetes](#provider\_kubernetes) | ~> 2.38 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_tags"></a> [tags](#module\_tags) | cloudopsworks/tags/local | 1.0.10 |

## Resources

| Name | Type |
| ---- | ---- |
| [helm_release.default](https://registry.terraform.io/providers/hashicorp/helm/latest/docs/resources/release) | resource |
| [helm_release.repo](https://registry.terraform.io/providers/hashicorp/helm/latest/docs/resources/release) | resource |
| [kubernetes_annotations.this](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/annotations) | resource |
| [kubernetes_config_map.config_map](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/config_map) | resource |
| [kubernetes_labels.this](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/labels) | resource |
| [kubernetes_manifest.external_secret](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/manifest) | resource |
| [kubernetes_manifest.external_secret_store](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/manifest) | resource |
| [kubernetes_namespace.this](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/namespace) | resource |
| [kubernetes_secret.secret_files](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/secret) | resource |
| [kubernetes_secret.secrets](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/secret) | resource |
| [google_client_config.current](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/client_config) | data source |
| [google_project.current](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/project) | data source |
| [google_secret_manager_secret_version.secret](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/secret_manager_secret_version) | data source |
| [google_secret_manager_secrets.secrets](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/secret_manager_secrets) | data source |
| [kubernetes_namespace.this](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/data-sources/namespace) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_absolute_path"></a> [absolute\_path](#input\_absolute\_path) | (Optional) Base directory for the values file, the values/ folder and the default local chart. Default: ".". | `string` | `"."` | no |
| <a name="input_config_map"></a> [config\_map](#input\_config\_map) | (Optional) ConfigMap built from plain files under absolute\_path/values and mounted in the pod. Default: {}. | `any` | `{}` | no |
| <a name="input_create_namespace"></a> [create\_namespace](#input\_create\_namespace) | (Optional) Create the namespace, then label it with the release name and version. Default: false. | `bool` | `false` | no |
| <a name="input_extra_tags"></a> [extra\_tags](#input\_extra\_tags) | Extra tags to add to the resources | `map(string)` | `{}` | no |
| <a name="input_helm_chart_name"></a> [helm\_chart\_name](#input\_helm\_chart\_name) | (Optional) Chart name in the repository; used only when helm\_repo\_url is set. Default: "". | `string` | `""` | no |
| <a name="input_helm_chart_path"></a> [helm\_chart\_path](#input\_helm\_chart\_path) | (Optional) Local chart path used when helm\_repo\_url is empty. Default: "" (absolute\_path/helm/charts). | `string` | `""` | no |
| <a name="input_helm_repo_url"></a> [helm\_repo\_url](#input\_helm\_repo\_url) | (Optional) Helm repository URL (HTTPS or oci://). Empty installs a local chart. Default: "". | `string` | `""` | no |
| <a name="input_is_hub"></a> [is\_hub](#input\_is\_hub) | Is this a hub or spoke configuration? | `bool` | `false` | no |
| <a name="input_namespace"></a> [namespace](#input\_namespace) | (Required) Kubernetes namespace for the Helm release and every supporting object. | `string` | n/a | yes |
| <a name="input_namespace_annotations"></a> [namespace\_annotations](#input\_namespace\_annotations) | (Optional) Annotations applied to the namespace when create\_namespace is true. Default: {}. | `any` | `{}` | no |
| <a name="input_org"></a> [org](#input\_org) | Organization details | <pre>object({<br/>    organization_name = string<br/>    organization_unit = string<br/>    environment_type  = string<br/>    environment_name  = string<br/>  })</pre> | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | (Required) GCP region of the GKE cluster. Used as the Secret Manager location of a SecretStore created in legacy discovery mode. | `string` | n/a | yes |
| <a name="input_release"></a> [release](#input\_release) | (Required) Helm release metadata object; release.name must be set. Default: {}. | `any` | `{}` | no |
| <a name="input_secret_files"></a> [secret\_files](#input\_secret\_files) | (Optional) Secret built from template files rendered with values pulled by secrets.secrets\_path\_filter, mounted in the pod. Default: {}. | `any` | `{}` | no |
| <a name="input_secrets"></a> [secrets](#input\_secrets) | (Optional) Google Secret Manager discovery filters or explicit External Secrets Operator references. Default: {}. | `any` | `{}` | no |
| <a name="input_spoke_def"></a> [spoke\_def](#input\_spoke\_def) | Spoke ID Number, must be a 3 digit number | `string` | `"001"` | no |
| <a name="input_values_file"></a> [values\_file](#input\_values\_file) | (Required) Helm values file path. Repository charts read absolute\_path/values\_file; local charts read it as given. | `string` | n/a | yes |
| <a name="input_values_overrides"></a> [values\_overrides](#input\_values\_overrides) | (Optional) Map of Helm value paths to string values, applied as set entries. Default: {}. | `any` | `{}` | no |

## Outputs

No outputs.
