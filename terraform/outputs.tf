output "jenkins_public_ip" {
  description = "Elastic IP of the Jenkins server"
  value       = aws_eip.jenkins.public_ip
}

output "jenkins_url" {
  description = "URL to access Jenkins UI"
  value       = "http://${aws_eip.jenkins.public_ip}:8080"
}

output "app_public_ip" {
  description = "Elastic IP of the application server"
  value       = aws_eip.app.public_ip
}

output "app_url" {
  description = "URL to access the application"
  value       = "http://${aws_eip.app.public_ip}:3000"
}

output "jenkins_ssh" {
  description = "SSH command for Jenkins server"
  value       = "ssh -i ~/.ssh/id_rsa ec2-user@${aws_eip.jenkins.public_ip}"
}

output "app_ssh" {
  description = "SSH command for app server"
  value       = "ssh -i ~/.ssh/id_rsa ec2-user@${aws_eip.app.public_ip}"
}
