output "instance_public_ip" {
  description = "The public IP address of the EC2 instance"
  value       = aws_instance.project_instance.public_ip
}

output "full_ssh_command" {
  description = "The full SSH command to connect to the EC2 instance"
  value       = "ssh -i ${var.ssh_private_key_path} ${var.ssh_user}@${aws_instance.project_instance.public_ip}"
}
