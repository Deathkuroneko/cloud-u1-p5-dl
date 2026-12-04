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
