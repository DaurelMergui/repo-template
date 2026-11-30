terraform {
  required_version = "~> 1.17"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.8"
    }
  }

  # State is local so the example runs with no account. For a real environment,
  # add a remote backend here (S3, GCS, azurerm, ...) and keep the state out of git.
}
