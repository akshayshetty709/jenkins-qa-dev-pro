output "pem_file" {
  value = local_sensitive_file.pem.filename
}

output "ec2_instance_id" {
  value = aws_instance.this.id
}

output "elastic_ip" {
  value = aws_eip.this.public_ip
}

output "ssh_command" {
  value = "ssh -i ${local_sensitive_file.pem.filename} ec2-user@${aws_eip.this.public_ip}"
}

output "s3_bucket_name" {
  value = aws_s3_bucket.this.bucket
}

output "cloudfront_distribution_id" {
  value = aws_cloudfront_distribution.this.id
}

output "cloudfront_domain_name" {
  value = aws_cloudfront_distribution.this.domain_name
}
