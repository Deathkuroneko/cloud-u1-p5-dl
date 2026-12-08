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
resource "aws_security_group" "mi-sg-elb" {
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
      referenced_security_group_id = aws_security_group.mi-sg-elb.id
}
# ssh
resource "aws_vpc_security_group_ingress_rule" "sgr_instancias_elb_2" {
      security_group_id = aws_security_group.mi-sg-ec2.id
      ip_protocol = "tcp"
      from_port = 22
      to_port = 22
      cidr_ipv4 =  "0.0.0.0/0"
}
# Salida
resource "aws_vpc_security_group_egress_rule" "sgr_instancias_elb_rules" {
      security_group_id = aws_security_group.mi-sg-ec2.id
      ip_protocol = -1
      from_port = 0
      to_port = 0
      cidr_ipv4 =  "0.0.0.0/0"
}
#EBL
# Reglas para el grupo de seguridad del EBL
# ENTRADA http
resource "aws_vpc_security_group_ingress_rule" "name" {
      security_group_id = aws_security_group.mi-sg-elb.id
      ip_protocol = "tcp"
      from_port = 80
      to_port = 80
      cidr_ipv4 =  "0.0.0.0/0"  
}
# SALIDA todo internet
resource "aws_vpc_security_group_egress_rule" "sgr-ebl_rules" {
      security_group_id = aws_security_group.mi-sg-elb.id
      ip_protocol = -1
      from_port = 0
      to_port = 0
      cidr_ipv4 =  "0.0.0.0/0"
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
}