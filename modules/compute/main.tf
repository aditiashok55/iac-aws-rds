
module "networking" {
    source = "../networking"
}

data "aws_ami" "ubuntu_24_04" {
  most_recent = true
  owners      = ["099720109477"]   # Canonical (official Ubuntu owner ID)

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

resource "aws_instance" "ec2-public-main-a" {
  ami           = data.aws_ami.ubuntu_24_04.id
  instance_type = "t2.micro"
  subnet_id     = module.networking.public_subnet_id
  vpc_security_group_ids = [
    module.networking.public_security_group_id
    ]
  key_name = "adi-test-key"

  tags = {
    Name = "${var.prefix}-ec2-public-main-a"
  }
}

resource "aws_instance" "ec2-private-main-a" {
  ami           = data.aws_ami.ubuntu_24_04.id
  instance_type = "t2.micro"
  subnet_id     = module.networking.private_subnet_id
  vpc_security_group_ids = [
    module.networking.private_security_group_id
    ]
  key_name               = "adi-test-key"

  tags = {
    Name = "${var.prefix}-ec2-private-main-a"
  }
}

resource "aws_instance" "ec2-proxy-main-a" {
  ami           = data.aws_ami.ubuntu_24_04.id
  instance_type = "t2.micro"
  subnet_id     = module.networking.proxy_subnet_id
  vpc_security_group_ids = [
    module.networking.proxy_security_group_id
    ]
  key_name               = "adi-test-key"

  tags = {
    Name = "${var.prefix}-proxy-main-a"
  }
}


// db 

resource "aws_rds_cluster" "postgresql-main" {
  cluster_identifier      = "aurora-cluster-demo"
  engine                  = "aurora-postgresql"
  availability_zones      = ["${var.region}a", "${var.region}b"]
  database_name           = "aditestdb"
  master_username         = "${var.db_master_username}"
  master_password         = "${var.db_master_password}"
  backup_retention_period = 5
  preferred_backup_window = "07:00-09:00"
  db_subnet_group_name    = module.networking.db_subnet_group_name   
  vpc_security_group_ids  = [module.networking.db_security_group_id]
  skip_final_snapshot       = true
  serverlessv2_scaling_configuration {
    min_capacity = 0.5
    max_capacity = 16.0   
  }
  
}

resource "aws_rds_cluster_instance" "cluster-instances-main" {
  count              = 1
  identifier         = "aurora-instance-${var.prefix}-${count.index}"
  cluster_identifier = aws_rds_cluster.postgresql-main.id
  instance_class     = "db.serverless"
  engine             = aws_rds_cluster.postgresql-main.engine
  engine_version     = aws_rds_cluster.postgresql-main.engine_version
  publicly_accessible = false
  
}

//////// testinggg
data "aws_iam_role" "rds_proxy" {
  name = "rds-proxy-role"   
}

resource "aws_secretsmanager_secret" "db_creds" {
  name        = "${var.prefix}-db-credentials-v2"   
  recovery_window_in_days = 0 //destroys completely when deleted
  description = "Credentials for RDS Proxy to connect to Aurora PostgreSQL"
}

resource "aws_secretsmanager_secret_version" "db_creds_version" {
  secret_id     = aws_secretsmanager_secret.db_creds.id

  secret_string = jsonencode({
    username            = "${var.db_master_username}"
    password            = "${var.db_master_password}"
    engine              = "aurora-postgresql"  
    host                = aws_rds_cluster.postgresql-main.endpoint
    port                = 5432
    dbClusterIdentifier = aws_rds_cluster.postgresql-main.id
  })
}

resource "aws_db_proxy" "main" {
  name           = "${var.prefix}-proxy"
  engine_family  = "POSTGRESQL"
  role_arn       = data.aws_iam_role.rds_proxy.arn

  vpc_subnet_ids         = [module.networking.proxy_subnet_id, module.networking.db_subnet_id]
  vpc_security_group_ids = [module.networking.proxy_security_group_id]

  auth {
    auth_scheme = "SECRETS"
    secret_arn  = aws_secretsmanager_secret.db_creds.arn
    iam_auth    = "DISABLED"
  }
  
}

resource "aws_db_proxy_target" "main" {
  db_proxy_name         = aws_db_proxy.main.name
  target_group_name     = "default"
  db_cluster_identifier = aws_rds_cluster.postgresql-main.id
}