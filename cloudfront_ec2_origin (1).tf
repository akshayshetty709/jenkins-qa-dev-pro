############################################
# Add an EC2 origin + behavior to an EXISTING CloudFront distribution
#
# NOTE: Terraform cannot "patch" a distribution. You must import it and
# then declare the FULL config (existing origins/behaviors + new ones),
# otherwise Terraform will remove whatever you leave out.
#
# Steps:
#   1. Fill in variables (distribution ID, EC2 public DNS, path pattern)
#   2. Run: terraform init
#   3. Run: terraform plan   -> copy any existing origins/behaviors from the
#      diff (or `aws cloudfront get-distribution-config --id <ID>`) into the
#      resource below until the plan only shows your NEW origin/behavior
#   4. terraform apply
############################################

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1" # CloudFront is global; region here is for the provider only
}

variable "distribution_id" {
  description = "Existing CloudFront distribution ID"
  type        = string
  default     = "E1234567890ABC"
}

variable "ec2_public_dns" {
  description = "EC2 public DNS name (CloudFront needs a DNS name, NOT an IP). Or use an ALB/Elastic IP DNS."
  type        = string
  default     = "ec2-1-2-3-4.compute-1.amazonaws.com"
}

variable "ec2_origin_id" {
  type    = string
  default = "ec2-origin"
}

variable "ec2_path_pattern" {
  description = "Path pattern routed to the EC2 origin"
  type        = string
  default     = "/api/*"
}

# Import the existing distribution into state (Terraform >= 1.5)
import {
  to = aws_cloudfront_distribution.this
  id = var.distribution_id
}

# AWS managed policies
data "aws_cloudfront_cache_policy" "caching_disabled" {
  name = "Managed-CachingDisabled"
}

data "aws_cloudfront_origin_request_policy" "all_viewer" {
  name = "Managed-AllViewer"
}

resource "aws_cloudfront_distribution" "this" {
  enabled         = true
  is_ipv6_enabled = true
  comment         = "Existing distribution (imported)"
  # aliases       = ["www.example.com"]       # copy from existing config
  # price_class   = "PriceClass_All"          # copy from existing config

  ############################################
  # EXISTING ORIGIN(S) - copy from your current distribution
  ############################################
  origin {
    origin_id   = "existing-s3-origin"                       # <-- change
    domain_name = "my-bucket.s3.us-east-1.amazonaws.com"     # <-- change

    # s3_origin_config {
    #   origin_access_identity = "origin-access-identity/cloudfront/XXXX"
    # }
    # or use origin_access_control_id = "XXXX"
  }

  ############################################
  # NEW: EC2 origin
  ############################################
  origin {
    origin_id   = var.ec2_origin_id
    domain_name = var.ec2_public_dns

    custom_origin_config {
      http_port                = 80
      https_port               = 443
      origin_protocol_policy   = "http-only" # use "https-only" if EC2 has a valid TLS cert
      origin_ssl_protocols     = ["TLSv1.2"]
      origin_read_timeout      = 30
      origin_keepalive_timeout = 5
    }

    # Optional: custom header so EC2/nginx can verify traffic came via CloudFront
    # custom_header {
    #   name  = "X-Origin-Verify"
    #   value = "some-secret-value"
    # }
  }

  ############################################
  # EXISTING default behavior - copy from current config
  ############################################
  default_cache_behavior {
    target_origin_id       = "existing-s3-origin" # <-- change
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    cache_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6" # Managed-CachingOptimized
  }

  ############################################
  # NEW: behavior routing /api/* to EC2
  ############################################
  ordered_cache_behavior {
    path_pattern           = var.ec2_path_pattern
    target_origin_id       = var.ec2_origin_id
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    cache_policy_id          = data.aws_cloudfront_cache_policy.caching_disabled.id
    origin_request_policy_id = data.aws_cloudfront_origin_request_policy.all_viewer.id
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
    # For custom domain:
    # acm_certificate_arn      = "arn:aws:acm:us-east-1:123456789012:certificate/xxxx"
    # ssl_support_method       = "sni-only"
    # minimum_protocol_version = "TLSv1.2_2021"
  }

  lifecycle {
    # Safety: stop accidental deletion of the live distribution
    prevent_destroy = true
  }
}

output "distribution_domain_name" {
  value = aws_cloudfront_distribution.this.domain_name
}
