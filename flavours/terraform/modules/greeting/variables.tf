variable "name" {
  description = "Who to greet. Lowercase letters, digits and hyphens."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,32}$", var.name))
    error_message = "name must be 1 to 32 characters: lowercase letters, digits and hyphens."
  }
}

variable "words" {
  description = "How many words the random suffix has."
  type        = number
  default     = 2

  validation {
    condition     = var.words >= 1 && var.words <= 5
    error_message = "words must be between 1 and 5."
  }
}
