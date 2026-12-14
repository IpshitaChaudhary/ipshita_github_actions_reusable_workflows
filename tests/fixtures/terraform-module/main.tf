terraform {
  required_version = ">= 1.5"
}

variable "name" {
  type        = string
  description = "Value stored in the example resource."
  default     = "demo"
}

# terraform_data is built into Terraform, so this module needs no provider or credentials.
resource "terraform_data" "example" {
  input = var.name
}

output "example_id" {
  description = "ID of the example resource."
  value       = terraform_data.example.id
}
