output "alb_dns_name" {
  value = aws_lb.app.dns_name
}

output "app_url" {
  value = "https://${local.full_domain}"
}

output "jenkins_public_ip" {
  value = aws_instance.jenkins.public_ip
}

output "jenkins_url" {
  value = "http://${aws_instance.jenkins.public_ip}:8080"
}

output "vpc_id" {
  value = aws_vpc.main.id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "autoscaling_group_name" {
  value = aws_autoscaling_group.app.name
}

output "route53_nameservers" {
  description = "If create_hosted_zone = true, copy these into your domain registrar's nameserver settings"
  value       = var.create_hosted_zone ? aws_route53_zone.primary[0].name_servers : ["N/A - using existing hosted zone"]
}
