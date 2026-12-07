variable "name" {
  description = "Name to use for or prefix resources with"
  type        = string
  default     = "langfuse"
}

variable "domain" {
  description = "Domain name used to host langfuse on (e.g., langfuse.company.com)"
  type        = string
}

variable "bucket_name" {
  description = "Name of the bucket. Defaults to the domain with dots as dashes plus the name, so changing the domain would replace the bucket."
  type        = string
  default     = null
}

variable "use_encryption_key" {
  description = "Whether or not to use an Encryption key for LLM API credential and integration credential store"
  type        = bool
  default     = true
}

variable "kubernetes_namespace" {
  description = "Namespace to deploy langfuse to"
  type        = string
  default     = "langfuse"
}

variable "subnetwork_cidr" {
  description = "CIDR block for Subnetwork"
  type        = string
  default     = "10.0.0.0/16"
}

variable "database_instance_tier" {
  description = "The machine type to use for the database instance"
  type        = string
  default     = "db-perf-optimized-N-2"
}

variable "database_instance_edition" {
  description = "The edition of the database instance"
  type        = string
  default     = "ENTERPRISE_PLUS"
}

variable "database_instance_availability_type" {
  description = "The availability type to use for the database instance"
  type        = string
  default     = "REGIONAL"
}

variable "database_transaction_log_retention_days" {
  description = "Days of transaction logs retained for point-in-time recovery. Only applies while database_pitr_enabled is true. Defaults to the edition maximum-compatible value: 14 for ENTERPRISE_PLUS (the Cloud SQL default), 7 for ENTERPRISE (its allowed maximum)."
  type        = number
  default     = null

  validation {
    # Ternary instead of ||: Terraform 1.3 does not short-circuit logical
    # operators, so comparisons against the null default would error.
    condition     = var.database_transaction_log_retention_days == null ? true : (var.database_transaction_log_retention_days >= 1 && var.database_transaction_log_retention_days <= 35)
    error_message = "database_transaction_log_retention_days must be between 1 and 35."
  }
}

variable "database_backup_enabled" {
  description = "Whether to enable Cloud SQL automated backups"
  type        = bool
  default     = true
}

variable "database_pitr_enabled" {
  description = "Whether to enable Cloud SQL point-in-time recovery"
  type        = bool
  default     = true
}

variable "cache_tier" {
  description = "The service tier of the instance"
  type        = string
  default     = "STANDARD_HA"
}

variable "cache_memory_size_gb" {
  description = "Redis memory size in GB"
  type        = number
  default     = 1
}

variable "deletion_protection" {
  description = "Whether or not to enable deletion_protection on data sensitive resources"
  type        = bool
  default     = true
}

variable "clickhouse_replicas" {
  description = "Number of ClickHouse replicas (single shard). The default of 3 provides a highly available setup. Only used when ClickHouse is deployed in-cluster."
  type        = number
  default     = 3

  validation {
    condition     = var.clickhouse_replicas >= 1
    error_message = "clickhouse_replicas must be at least 1."
  }
}

variable "clickhouse_keeper_replicas" {
  description = "Number of ClickHouse Keeper replicas. Must be 1, 3 or 5 to maintain quorum. Only used when ClickHouse is deployed in-cluster."
  type        = number
  default     = 3

  validation {
    condition     = contains([1, 3, 5], var.clickhouse_keeper_replicas)
    error_message = "clickhouse_keeper_replicas must be 1, 3 or 5."
  }
}

variable "clickhouse_storage_size" {
  description = "Size of the persistent volume of each ClickHouse replica"
  type        = string
  default     = "100Gi"
}

variable "clickhouse_keeper_storage_size" {
  description = "Size of the persistent volume of each ClickHouse Keeper replica"
  type        = string
  default     = "10Gi"
}

variable "clickhouse_storage_class" {
  description = "StorageClass used for the ClickHouse and ClickHouse Keeper volumes"
  type        = string
  default     = "premium-rwo"
}

variable "clickhouse_resources" {
  description = "Resource requests and limits for each ClickHouse replica"
  type = object({
    cpu    = optional(string, "2")
    memory = optional(string, "8Gi")
  })
  default = {}
}

variable "clickhouse_operator_chart_version" {
  description = "Version of the ClickHouse operator Helm chart (oci://ghcr.io/clickhouse/clickhouse-operator-helm). The default matches the version the Langfuse Helm chart is tested against."
  type        = string
  default     = "0.0.5"
}

variable "cert_manager_chart_version" {
  description = "Version of the cert-manager Helm chart. cert-manager issues the certificates for the ClickHouse operator admission webhooks."
  type        = string
  default     = "v1.20.2"
}

variable "external_clickhouse" {
  description = "Use an external ClickHouse deployment (e.g. ClickHouse Cloud) instead of deploying ClickHouse into the GKE cluster. Set external_clickhouse_password as well. Prefix the host with https:// to connect via HTTPS. The defaults match ClickHouse Cloud; set cluster_enabled = false for ClickHouse Cloud on Azure or single-node deployments."
  type = object({
    host            = string
    http_port       = optional(number, 8443)
    native_port     = optional(number, 9440)
    username        = optional(string, "default")
    database        = optional(string, "default")
    cluster_enabled = optional(bool, true)
    migration_ssl   = optional(bool, true)
  })
  default = null
}

variable "external_clickhouse_password" {
  description = "Password for the external ClickHouse user. Required when external_clickhouse is set."
  type        = string
  default     = ""
  sensitive   = true
}

variable "langfuse_chart_version" {
  description = "Version of the Langfuse Helm chart to deploy. The AI gateway needs >= 2.3 (written without a patch component so update-langfuse-versions.yml does not rewrite the floor), which wires Redis for spend limits into langfuse.gateway.*."
  type        = string
  default     = "2.3.2"
}

variable "app_version" {
  description = "Langfuse application version (Docker image tag) to deploy, e.g. \"4.94.0\". Defaults to the latest Langfuse release at the time this module version was published. See https://github.com/langfuse/langfuse/releases."
  type        = string
  default     = "4.94.0"
}

variable "additional_helm_values" {
  description = "Additional Helm values to pass to the Langfuse Helm chart. Each entry is a YAML-encoded string that will be merged with the default values."
  type        = list(string)
  default     = []
}

variable "additional_env" {
  description = "Additional environment variables to add to the Langfuse container. Supports both direct values and Kubernetes valueFrom references (secrets, configMaps)."
  type = list(object({
    name = string
    # Direct value (mutually exclusive with valueFrom)
    value = optional(string)
    # Kubernetes valueFrom reference (mutually exclusive with value)
    valueFrom = optional(object({
      # Reference to a Secret key
      secretKeyRef = optional(object({
        name = string
        key  = string
      }))
      # Reference to a ConfigMap key
      configMapKeyRef = optional(object({
        name = string
        key  = string
      }))
    }))
  }))
  default = []

  validation {
    condition = alltrue([
      for env in var.additional_env :
      (env.value != null && env.valueFrom == null) || (env.value == null && env.valueFrom != null)
    ])
    error_message = "Each environment variable must have either 'value' or 'valueFrom' specified, but not both."
  }
}

variable "create_dns_zone" {
  description = "Whether to create a Google Cloud DNS managed zone and A records (for domain and, when enable_ai_gateway is true, gateway_domain). Set to `false` if you manage DNS externally."
  type        = bool
  default     = true
}

variable "ssl_certificate_name" {
  description = "Name of an existing SSL certificate to use. If not provided, a managed certificate will be created. When enable_ai_gateway is true and gateway_ssl_certificate_name is unset, this certificate is also used for gateway_domain and must cover it."
  type        = string
  default     = ""
}

variable "ssl_certificate_body" {
  description = "Content of the SSL certificate (public key). When enable_ai_gateway is true and gateway_ssl_certificate_name is unset, this certificate is also used for gateway_domain and must cover it."
  type        = string
  default     = ""
}

variable "ssl_certificate_private_key" {
  description = "Content of the SSL certificate private key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "provision_static_ip" {
  description = "Whether to provision static global IPs for the Ingresses (and a dedicated static IP for the AI gateway Ingress when enable_ai_gateway is true). Set to true if you need stable IPs for DNS configuration before deployment."
  type        = bool
  default     = false
}

# AI gateway
variable "enable_ai_gateway" {
  description = "Deploy the Langfuse AI gateway behind a dedicated GKE Ingress on gateway_domain with its own Google-managed SSL certificate and Cloud DNS A record (when create_dns_zone is true). Requires langfuse_chart_version >= 2.3."
  type        = bool
  default     = false
}

variable "gateway_domain" {
  description = "Domain name for the Langfuse AI gateway. Defaults to gateway.<domain>. When create_dns_zone is true, this must be a subdomain of domain so its A record can be created in the module's Cloud DNS zone."
  type        = string
  default     = null

  validation {
    # Ternary instead of ||: Terraform 1.3 does not short-circuit logical
    # operators, so trimspace() on the null default would error.
    condition     = var.gateway_domain == null ? true : trimspace(var.gateway_domain) != ""
    error_message = "gateway_domain must be a non-empty hostname."
  }
}

variable "gateway_ssl_certificate_name" {
  description = "Name of an existing GCP SSL certificate for gateway_domain when enable_ai_gateway is true. If unset, falls back to ssl_certificate_name or ssl_certificate_body if configured; otherwise a dedicated Google-managed SSL certificate is created for gateway_domain."
  type        = string
  default     = ""
}

variable "postgres_version" {
  description = "Version of PostgreSQL to use for the database instance"
  type        = string
  default     = "POSTGRES_16"
}

variable "retention_days" {
  description = "Keep Langfuse data for this many days (null keeps everything). Sets a lifecycle rule on the bucket (events, media and exports), a TTL on the ClickHouse tables traces, observations, scores and blob_storage_file_log (applied by a Job; only when ClickHouse is deployed in-cluster), and a daily CronJob that deletes older rows of media, observation_media, trace_media and trace_sessions in Postgres. Open source Langfuse has no built-in retention (project data retention is Enterprise only). Media linked to dataset items is not protected. Minimum 2."
  type        = number
  default     = null

  validation {
    condition     = var.retention_days == null ? true : var.retention_days >= 2
    error_message = "retention_days must be at least 2 (or null to keep everything)."
  }
}

variable "retention_postgres_schedule" {
  description = "Cron schedule (UTC) of the Postgres retention CronJob. Only used when retention_days is set."
  type        = string
  default     = "17 3 * * *"
}

variable "retention_clickhouse_image" {
  description = "Image with clickhouse-client used by the ClickHouse retention Job. Keep it close to the ClickHouse server version of the Langfuse Helm chart."
  type        = string
  default     = "clickhouse/clickhouse-server:26.4"
}

variable "retention_postgres_image" {
  description = "Image with psql used by the Postgres retention CronJob."
  type        = string
  default     = "postgres:16-alpine"
}
