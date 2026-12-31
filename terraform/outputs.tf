output "public_ip" {
  description = "Server's public IP address"
  value       = aws_instance.netwatch.public_ip
}

output "url" {
  description = "Open this in your browser (give it 2-3 minutes after apply)"
  value       = "http://${aws_instance.netwatch.public_dns}"
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/netwatch ubuntu@${aws_instance.netwatch.public_ip}"
}
