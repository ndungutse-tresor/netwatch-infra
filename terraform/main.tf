# Find the newest official Ubuntu 24.04 image (Canonical's AWS account is 099720109477).
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

# Use the default network (VPC) that every AWS account has, to keep this project small.
data "aws_vpc" "default" {
  default = true
}

resource "aws_key_pair" "deployer" {
  key_name   = "netwatch-deployer"
  public_key = file(pathexpand(var.public_key_path))
}

# Firewall rules for the server.
resource "aws_security_group" "netwatch" {
  name        = "netwatch-sg"
  description = "Web from anywhere, SSH only from my IP"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH from my IP only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  egress {
    description = "Server may reach the internet (to pull the image and run checks)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "netwatch" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.deployer.key_name
  vpc_security_group_ids = [aws_security_group.netwatch.id]

  # First-boot script: installs Docker and starts the container. See user-data.sh.tftpl.
  user_data = templatefile("${path.module}/user-data.sh.tftpl", {
    image   = var.image
    targets = var.targets
  })
  user_data_replace_on_change = true

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
  }

  # Require IMDSv2 tokens: blocks a common way to steal the server's cloud credentials.
  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "netwatch-server"
  }
}
