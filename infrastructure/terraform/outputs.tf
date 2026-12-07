output "aws_region" {
  description = "AWS deployment region"
  value       = var.aws_region
}

output "vpc_id" {
  description = "ID of the project VPC"
  value       = aws_vpc.main.id
}

output "subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public.id
}

output "security_group_id" {
  description = "ID of the EC2 security group"
  value       = aws_security_group.ec2.id
}

output "instance_id" {
  description = "ID of the EC2 instance"
  value       = aws_instance.app.id
}

output "public_ip" {
  description = "Public IPv4 address of EC2"
  value       = aws_instance.app.public_ip
}

output "private_ip" {
  description = "Private IPv4 address of EC2"
  value       = aws_instance.app.private_ip
}

output "ssh_command" {
  description = "Command to connect to EC2"
  value       = "ssh -i ~/.ssh/ticket-management-key.pem ec2-user@${aws_instance.app.public_ip}"
}

output "ssh_tunnel_command" {
  description = "Access FastAPI securely through SSH"
  value       = "ssh -i ~/.ssh/ticket-management-key.pem -N -L 8000:127.0.0.1:8000 ec2-user@${aws_instance.app.public_ip}"
}

output "github_deploy_role_arn" {
  description = "IAM role assumed by GitHub Actions using OIDC"
  value       = aws_iam_role.github_deploy.arn
}

output "ec2_ssm_role_name" {
  description = "IAM role used by EC2 for Systems Manager"
  value       = aws_iam_role.ec2_ssm.name
}
