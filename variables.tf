variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Prefix used for naming resources"
  type        = string
  default     = "myapp"
}

variable "instance_type" {
  type    = string
  default = "t3.medium"
}

variable "root_volume_size" {
  description = "Root EBS volume size in GB"
  type        = number
  default     = 100
}

variable "ssh_cidr" {
  description = "CIDR allowed to SSH. Restrict this to your own IP, e.g. 203.0.113.10/32"
  type        = string
  default     = "0.0.0.0/0"
}

variable "app_port" {
  description = "Port your app listens on at the EC2 (CloudFront connects here over HTTP)"
  type        = number
  default     = 80
}

variable "s3_path_pattern" {
  description = "CloudFront path pattern routed to the S3 origin"
  type        = string
  default     = "/static/*"
}
