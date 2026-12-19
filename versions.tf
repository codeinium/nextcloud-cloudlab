terraform {
  required_version = ">= 1.5.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "= 0.238.0"
    }
  }
}

# The provider obtains the temporary IAM token from YC_TOKEN.
provider "yandex" {
  folder_id = local.folder_id
  zone      = local.zone
}
