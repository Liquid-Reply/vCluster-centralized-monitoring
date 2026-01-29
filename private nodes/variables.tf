variable "region" {
  type    = string
  default = ""
}

variable "allowed_ip" {
  description = "Public IP allowed to access EKS API"
  type        = string
  default = ""
}

variable "vpc_id" {
  type = string
  default = ""
}

variable "subnet_ids" {
  type = list(string)
  default = ["", "", ""]
}