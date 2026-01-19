variable "project_id" {
  type = string
  default = "alexandra-fefler-sandbox"
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "zone" {
  type = string
  default = "us-central1-a"
}

# variable "db_name" {
#   type = string
#   default = "db"
# }

# variable "db_user" {
#   type = string
#   default = "app_user"
# }

# variable "db_password" {
#   type = string
#   sensitive = true
# }

variable "app_image" {
  description = "Container image for the app"
  type        = string
  default     = "nginx"
}