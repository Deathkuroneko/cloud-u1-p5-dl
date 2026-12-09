# Configuracion del proveedor AWS
provider "aws" {
      region = "us-east-1" #region donde se deplegaran los recursos
}     

#Creamos el security group EC2
resource "aws_security_group" "mi-sg-ec2" {
      name = "mi-security-group-terraform-instancias"
      description = "para instancias para el load"
      vpc_id = "vpc-0faef9fe8b4a0ada4"
}

#Creamos el security group ELB
resource "aws_security_group" "mi-sg-elb-terraform" {
      name = "mi-security-group-terraform-elb"
      description = "para el load balancing"
      vpc_id = "vpc-0faef9fe8b4a0ada4"
}

# SOLO CREAR las reglas de entrada y salida para los sg y crear las tres instancias y vincular
# Entrada http
resource "aws_vpc_security_group_ingress_rule" "sgr_instancias_elb" {
      security_group_id = aws_security_group.mi-sg-ec2.id
      from_port = 80
      to_port = 80
      ip_protocol = "tcp"
      referenced_security_group_id = aws_security_group.mi-sg-elb-terraform.id
}
# ssh (opcional - aunque no es necesario con el balanceador de carga)
resource "aws_vpc_security_group_ingress_rule" "sgr_instancias_elb_2" {
      security_group_id = aws_security_group.mi-sg-ec2.id
      ip_protocol = "tcp"
      from_port = 22
      to_port = 22
      cidr_ipv4 =  "0.0.0.0/0"
}
# Salida 
# SALIDA EC2: permitir todos los protocolos
resource "aws_vpc_security_group_egress_rule" "sgr_instancias_elb_rules" {
    security_group_id = aws_security_group.mi-sg-ec2.id
    ip_protocol       = "-1"
    cidr_ipv4         = "0.0.0.0/0"
}

#EBL
# Reglas para el grupo de seguridad del EBL
# ENTRADA http
resource "aws_vpc_security_group_ingress_rule" "name" {
      security_group_id = aws_security_group.mi-sg-elb-terraform.id
      ip_protocol = "tcp"
      from_port = 80
      to_port = 80
      cidr_ipv4 =  "0.0.0.0/0"  
}
# SALIDA 
# http
resource "aws_vpc_security_group_egress_rule" "sgr-http-ebl_rules" {
      security_group_id = aws_security_group.mi-sg-elb-terraform.id
      ip_protocol = "tcp"
      from_port = 80
      to_port = 80
      referenced_security_group_id = aws_security_group.mi-sg-ec2.id
}

# No se requiere para as reglas de salida
resource "aws_instance" "mi_instancia_2" {
      ami = "ami-0c230065b91270bc6" # Amazon Linux
      instance_type = "t3.medium" # tipo
      key_name = "mi-primera-llaves-dl" # el par de llaves
      count = 3 # numero de instancias
      tags = {
      Name = "Instancias-para-ELB-${count.index + 1}" # Nombre de la instancia
      }
      vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id] #asignamos el security group a la instancia 
      user_data = <<-USER_DATA
      #!/bin/bash

      # Actualizar e instalar Apache
      dnf update -y
      dnf install -y httpd

      # Habilitar e iniciar Apache
      systemctl enable --now httpd

      # Obtener informacion de la instancia
      IP=$(hostname -I)
      USUARIO=$(whoami)
      HOSTNAME=$(hostname)
      FECHA=$(date)

      # Crear pagina HTML
      cat > /var/www/html/index.html <<HTML_EOF
      <!DOCTYPE html>
      <html lang="es">
      <head>
      <meta charset="UTF-8">
      <title>Mi instancia EC2</title>
      </head>
      <body>
      <h1>Bienvenidos a AWS</h1>
      <h2>Informacion del servidor</h2>
      <p>IP: $IP</p>
      <p>Usuario: $USUARIO</p>
      <p>Hostname: $HOSTNAME</p>
      <p>Fecha: $FECHA</p>
      </body>
      </html>
      HTML_EOF
      USER_DATA
}

// Crear el aplicaction load balancer
resource "aws_lb" "mi-alb-terraform" {
      name = "mi-alb-desde-terraform"
      // false: balanceador publico, true: interno/privado
      internal = false
      load_balancer_type = "application"
      ip_address_type = "ipv4"
      security_groups = [aws_security_group.mi-sg-elb-terraform.id]
      subnets = ["subnet-0390ef741704dea8b",
                  "subnet-071d8f1e35ebd693f",
                  "subnet-0e45b1d4fadca12b1",
                  "subnet-0afec4937000a6266",
                  "subnet-0c76c2051e22650da",
                  "subnet-074bb24fb8af61731"]
      tags = {
        Name = "ELB-terraform"
      }
}

// crear el target group
resource "aws_lb_target_group" "my-target-group" {
      name = "mi-target-gruop-terraform"
      port = 80
      protocol = "HTTP"
      protocol_version = "HTTP1"
      target_type = "instance"
      // vpc de las instancias
      vpc_id = "vpc-0faef9fe8b4a0ada4"
      load_balancing_algorithm_type = "round_robin"
      //health check
      health_check {
        //habilitar comprobaciones
        enabled = true
        // protocolo
        protocol = "HTTP"
        port = 80
        path = "/"
        interval = 30
        timeout = 5 // tiempo maximo de espera
        healthy_threshold = 2 // numero de respuestas exitosas para considerar sano
        unhealthy_threshold = 2 // numero de respuestas falliidas para considerar la instancias fallida
        matcher = "200"      
      }
      tags = {
        Name = "mi-target-gruops-terraform"
      }
}
# Asociar las instancias la target group
resource "aws_lb_target_group_attachment" "mi-target-group-instancias-attachment" {
      count            = 3
      //identificador de ARN del target group al que se asociaran las intancias EC2
      target_group_arn = aws_lb_target_group.my-target-group.arn
      //identificador de la instancias EC2 que se asociaran las instancias al target group
      target_id        = aws_instance.mi_instancia_2[count.index].id
      //puerto donde estan escuchando las instancias
      port             = 80
}

// crear el listener del ALB
resource "aws_lb_listener" "mi-listner-http" {
      // identificador ARN del ELB al que se asociara el listener
      load_balancer_arn = aws_lb.mi-alb-terraform.arn
      // puerto que esta escuchando el listener
      port              = 80
      protocol          = "HTTP"
      default_action {
            type             = "forward"
            target_group_arn = aws_lb_target_group.my-target-group.arn
      }
}