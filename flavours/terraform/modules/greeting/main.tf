# A credential-free example: a random suffix and a value derived from it.
# Replace this module with your own; the CI gates around it stay the same.
resource "random_pet" "suffix" {
  length = var.words
}

locals {
  greeting = "hello-${var.name}-${random_pet.suffix.id}"
}
