provider "aws" {
  region = "us-east-1"
}

# ==========================================
# SECURITY GROUP
# ==========================================
resource "aws_security_group" "mi-sg-rds1" {
  name        = "mi-security-group-rds1"
  description = "Security Group PostgreSQL"
  vpc_id      = "vpc-03d43d52609e4ebb4"
  tags = {
    Name = "SG-RDS1"
  }
}

# Permitir conexiones PostgreSQL desde la VPC
resource "aws_vpc_security_group_ingress_rule" "postgresql1" {
  security_group_id            = aws_security_group.mi-sg-rds1.id
  referenced_security_group_id = "sg-02bff4d6a084b4062"
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}

# ==========================================
# DB SUBNET GROUP
# ==========================================
resource "aws_db_subnet_group" "mi-subnet-group1" {
  name = "mi-subnet-group-rds1"
  subnet_ids = [
    "subnet-09a8ea9bad083fcec",
    "subnet-0a3d09ceee706d883",
    "subnet-051e5869f89771222",
    "subnet-0adfc95fd523b3407",
    "subnet-0853ff034be4a42c7",
    "subnet-089f13d40d3e325cb"
  ]
  tags = {
    Name = "Mi-Subnet-Group-RDS1"
  }
}
# ==========================================
# RDS MULTI-AZ CLUSTER
# ==========================================
resource "aws_rds_cluster" "mi-cluster1" {
  cluster_identifier        = "mi-cluster1-postgresql1"
  engine                    = "postgres"
  engine_version            = "16"
  db_cluster_instance_class = "db.c6gd.medium"
  # Almacenamiento
  allocated_storage = 100
  storage_type      = "io1"
  iops              = 1000
  # Base de datos
  database_name   = "midatabase"
  master_username = "postgres"
  master_password = "MiClave123456"
  port            = 5432
  # Zonas de disponibilidad
  availability_zones = [
    "us-east-1a",
    "us-east-1b",
    "us-east-1c"
  ]
  # Configuracion de red
  db_subnet_group_name = aws_db_subnet_group.mi-subnet-group1.name
  vpc_security_group_ids = [
    aws_security_group.mi-sg-rds1.id
  ]
  publicly_accessible = false
  # Backups y seguridad
  backup_retention_period = 1
  storage_encrypted       = true
  # Facilitar la eliminacion en el taller
  skip_final_snapshot = true
  deletion_protection = false
  tags = {
    Name = "Mi-Cluster-PostgreSQL1"
  }
}
# backup manual
resource "aws_db_cluster_snapshot" "backup-manual-cluster" {
  db_cluster_identifier          = aws_rds_cluster.mi-cluster1.id
  db_cluster_snapshot_identifier = "snapshot-12222026"
}