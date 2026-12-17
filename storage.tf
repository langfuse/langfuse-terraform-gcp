locals {
  # Convert domain to bucket-friendly format (e.g., company.com -> company-com)
  bucket_prefix = replace(var.domain, ".", "-")
}

resource "google_storage_bucket" "langfuse" {
  name                        = "${local.bucket_prefix}-${var.name}"
  location                    = data.google_client_config.current.region
  force_destroy               = !var.deletion_protection
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  # Optional expiry of everything in the bucket (events, media and exports).
  # "ANY" matters because the bucket is versioned: deleting a live object only
  # turns it into a noncurrent version, and the same rule then removes that
  # version on a later pass, as its age still counts from its creation.
  dynamic "lifecycle_rule" {
    for_each = var.storage_retention_days == null ? [] : [var.storage_retention_days]
    content {
      action {
        type = "Delete"
      }
      condition {
        age        = lifecycle_rule.value
        with_state = "ANY"
      }
    }
  }
}

# Allow all access on bucket for langfuse user
resource "google_storage_bucket_iam_binding" "langfuse" {
  for_each = toset([
    "storage.admin",
    "storage.objectAdmin",
  ])

  bucket = google_storage_bucket.langfuse.name
  role   = "roles/${each.value}"
  members = [
    "serviceAccount:${google_service_account.langfuse.email}",
  ]
}
