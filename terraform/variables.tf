# ─── Terraform Variables ────────────────────────────────────

variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance type (t2.medium recommended for microk8s)"
  type        = string
  default     = "t2.medium"
}

variable "key_name" {
  description = "Name of the SSH key pair in AWS"
  type        = string
  default     = "project3-key"
}

variable "allowed_cidr" {
  description = "CIDR block allowed to access the instance (your IP)"
  type        = string
  default     = "0.0.0.0/0"  # ⚠️ Restrict to your IP in production
}

variable "project_name" {
  description = "Project name for tagging resources"
  type        = string
  default     = "taskmanager"
}
