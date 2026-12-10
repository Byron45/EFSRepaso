output "URL_ALB" {
  description = "URL del balanceador"
  value       = "http://${aws_lb.mi-alb.dns_name}"
}

output "ids_instancias" {
  description = "IDs de las instancias"
  value       = aws_instance.instancia-web-N[*].id
}

output "IPs_publicas" {
  description = "IPs publicas de las instancias"
  value       = aws_instance.instancia-web-N[*].public_ip
}

output "id_efs" {
  description = "ID del EFS"
  value       = aws_efs_file_system.mi-efs.id
}
