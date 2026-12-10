provider "aws" {
  region = var.region
}

//Security Group EC2
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-security-group-instancias-ec2"
  description = "Security Group de las instancias EC2"
  vpc_id      = "vpc-03ccd8a33c26962aa"
}

//Security Group ELB
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-security-group-elb"
  description = "Security Group del ELB"
  vpc_id      = "vpc-03ccd8a33c26962aa"
}

//Security Group EFS
resource "aws_security_group" "mi-sg-efs" {
  name        = "mi-security-group-efs"
  description = "Security Group del EFS"
  vpc_id      = "vpc-03ccd8a33c26962aa"
}

//Reglas de Entrada EC2
//HTTP
resource "aws_vpc_security_group_ingress_rule" "ingress-http-ec2" {
  security_group_id            = aws_security_group.mi-sg-ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
}
//SSH
resource "aws_vpc_security_group_ingress_rule" "ingress-ssh-ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

//Reglas de Salida EC2
//All Traffic
resource "aws_vpc_security_group_egress_rule" "egress-all-traffic-ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

//Reglas de Entrada ELB
//HTTP
resource "aws_vpc_security_group_ingress_rule" "ingress-http-elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

//Reglas de Salida ELB
//HTTP
resource "aws_vpc_security_group_egress_rule" "egress-http-elb" {
  security_group_id            = aws_security_group.mi-sg-elb.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.mi-sg-ec2.id
}

//Reglas de Entrada EFS
//TCP 2049
resource "aws_vpc_security_group_ingress_rule" "ingress-efs" {
  security_group_id            = aws_security_group.mi-sg-efs.id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
  referenced_security_group_id = aws_security_group.mi-sg-ec2.id
}

//EFS
resource "aws_efs_file_system" "mi-efs" {
  creation_token = "mi-efs"

  tags = {
    Name = "mi-efs"
  }
}

//Mount target del EFS (misma subred que las instancias)
resource "aws_efs_mount_target" "mi-mount-target" {
  file_system_id  = aws_efs_file_system.mi-efs.id
  subnet_id       = var.subredes[0]
  security_groups = [aws_security_group.mi-sg-efs.id]
}

//Creacion de las Instancias
resource "aws_instance" "instancia-web-N" {
  count                       = var.cantidad_instancias
  ami                         = var.AMI
  instance_type               = var.tipo_instancia
  key_name                    = var.nombre_llave
  subnet_id                   = var.subredes[0]
  vpc_security_group_ids      = [aws_security_group.mi-sg-ec2.id]
  user_data_replace_on_change = true
  depends_on = [
    aws_vpc_security_group_egress_rule.egress-all-traffic-ec2,
    aws_efs_mount_target.mi-mount-target
  ]

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y httpd git postgresql15 postgresql15-server amazon-efs-utils
    systemctl enable --now httpd

    # ---- Pagina web desde GitHub ----
    rm -rf /tmp/web /var/www/html/*
    git clone https://github.com/Byron45/aws_repaso.git /tmp/web
    cp -r /tmp/web/* /var/www/html/

    sed -i "s/__HOSTNAME__/$(hostname)/g" /var/www/html/index.html
    sed -i "s/__IP__/$(hostname -I | awk '{print $1}')/g" /var/www/html/index.html

    # ---- EFS ----
    mkdir -p /mnt/efs
    mount -t efs ${aws_efs_file_system.mi-efs.id}:/ /mnt/efs
    echo "Archivo creado por $(hostname) - Estudiante: ${var.nombre_estudiante}" > /mnt/efs/$(hostname).txt
    ls /mnt/efs > /var/www/html/efs.txt

    # ---- PostgreSQL ----
    postgresql-setup --initdb
    systemctl enable --now postgresql

    cd /tmp
    sudo -u postgres psql -c "CREATE TABLE estudiantes (id SERIAL PRIMARY KEY, nombre VARCHAR(50), servidor VARCHAR(80));"
    sudo -u postgres psql -c "INSERT INTO estudiantes (nombre, servidor) VALUES ('${var.nombre_estudiante}', '$(hostname)');"
    sudo -u postgres psql -c "SELECT * FROM estudiantes;" > /var/www/html/consulta.txt
  EOF

  tags = {
    Name = "instancia-web-${count.index + 1}"
  }
}

//ALB
resource "aws_lb" "mi-alb" {
  name               = "mi-alb"
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.mi-sg-elb.id]
  subnets            = var.subredes

  tags = {
    Name = "mi-alb"
  }
}

//Target Group
resource "aws_lb_target_group" "mi-target-group" {
  name                          = "mi-target-group"
  port                          = 80
  protocol                      = "HTTP"
  protocol_version              = "HTTP1"
  target_type                   = "instance"
  vpc_id                        = "vpc-03ccd8a33c26962aa"
  load_balancing_algorithm_type = "round_robin"

  health_check {
    enabled             = true
    protocol            = "HTTP"
    port                = 80
    path                = "/"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = "200"
  }

  tags = {
    Name = "mi-target-group"
  }
}

//Attachments
resource "aws_lb_target_group_attachment" "mi-target-group-attachment" {
  count            = var.cantidad_instancias
  target_group_arn = aws_lb_target_group.mi-target-group.arn
  target_id        = aws_instance.instancia-web-N[count.index].id
  port             = 80
}

//Listener
resource "aws_lb_listener" "mi-listener" {
  load_balancer_arn = aws_lb.mi-alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.mi-target-group.arn
  }
}
