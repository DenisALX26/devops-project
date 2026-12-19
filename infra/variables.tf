variable "vpc_cidr" {
  description = "CIDR block for the project VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.0.0/24"
}

variable "personal_ip" {
  description = "Your personal IP address for SSH access"
  type        = string
}

variable "public_key" {
  description = "Your public SSH key for EC2 instance access"
  type        = string
}

variable "ssh_private_key_path" {
  description = "Path to your private SSH key for EC2 instance access"
  type        = string
}

variable "ssh_user" {
  description = "The SSH user for the EC2 instance"
  type        = string
  default     = "ubuntu"
}