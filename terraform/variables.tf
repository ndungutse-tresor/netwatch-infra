variable "region" {
  description = "AWS region to deploy in"
  type        = string
  default     = "eu-west-1" # Ireland
}

variable "instance_type" {
  description = "VM size. t3.micro is small and covered by the AWS free tier in most regions; check your account's free tier page."
  type        = string
  default     = "t3.micro"
}

variable "my_ip_cidr" {
  description = "Your own public IP with /32, for example 41.186.10.20/32. Only this address may open SSH (port 22)."
  type        = string

  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0)) && var.my_ip_cidr != "0.0.0.0/0"
    error_message = "Give your own IP as a CIDR such as 41.186.10.20/32, not 0.0.0.0/0."
  }
}

variable "public_key_path" {
  description = "Path to the SSH public key to install on the server"
  type        = string
  default     = "~/.ssh/netwatch.pub"
}

variable "image" {
  description = "Container image to run"
  type        = string
  default     = "ghcr.io/ndungutse-tresor/netwatch-api:latest"
}

variable "targets" {
  description = "Value of the app's TARGETS setting"
  type        = string
  default     = "1.1.1.1:53,google.com:443,github.com:22"
}
