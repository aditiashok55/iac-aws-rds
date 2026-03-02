resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  tags = {
    Name = "${var.prefix}-main"
  }
}

// subnets

resource "aws_subnet" "public-subnet-main-a" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "your_CIDR/24" # Replace with your actual CIDR address
  availability_zone= "${var.region}a"

  map_public_ip_on_launch = true

  tags = {
    Name = "${var.prefix}-public-subnet-main-a"
  }
}

resource "aws_subnet" "private-subnet-main-a" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "your_CIDR/24" # Replace with your actual CIDR address
  availability_zone= "${var.region}a"

  map_public_ip_on_launch = false

  tags = {
    Name = "${var.prefix}-private-subnet-main-a"
  }
}

resource "aws_subnet" "proxy-subnet-main-a" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "your_CIDR/25" # Replace with your actual CIDR address
  availability_zone= "${var.region}a"

  map_public_ip_on_launch = false

  tags = {
    Name = "${var.prefix}-proxy-subnet-main-a"
  }
}

resource "aws_subnet" "db-subnet-main-a" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "your_CIDR/25" # Replace with your actual CIDR address
  availability_zone= "${var.region}b"

  map_public_ip_on_launch = false

  tags = {
    Name = "${var.prefix}-db-subnet-main-a"
  }
}

// igw

resource "aws_internet_gateway" "gw-main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.prefix}-gw-main"
  }
}

resource "aws_eip" "eip-main" {
  count  = 2
  tags = {
    Name = "${var.prefix}-eip-main"
  }
}

// natg

resource "aws_nat_gateway" "nat-gateway-main" {
  subnet_id     = aws_subnet.public-subnet-main-a.id
  connectivity_type = "public"
  allocation_id = aws_eip.eip-main[0].id
  tags = {
    Name = "${var.prefix}-nat-gateway-main"
  }

  # To ensure proper ordering, it is recommended to add an explicit dependency
  # on the Internet Gateway for the VPC.
  depends_on = [aws_internet_gateway.gw-main]
}

// rts

resource "aws_route_table" "rt-public-main" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block           = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw-main.id
  }

  tags = {
   Name = "${var.prefix}-rt-public-main"
  }
}

resource "aws_route_table_association" "public-subnet-main-a" {
  subnet_id      = aws_subnet.public-subnet-main-a.id
  route_table_id = aws_route_table.rt-public-main.id
}

resource "aws_route_table" "rt-private-main" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block           = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat-gateway-main.id
  }

  tags = {
   Name = "${var.prefix}-rt-private-main"
  }
}

resource "aws_route_table_association" "private-subnet-main-a" {
  subnet_id      = aws_subnet.private-subnet-main-a.id
  route_table_id = aws_route_table.rt-private-main.id
}

// sgs

resource "aws_security_group" "allow_tls_public" {
  name        = "${var.prefix}-allow_tls_public"
  description = "Allow TLS inbound traffic and all outbound traffic"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.prefix}-allow_tls_public"
  }
}

resource "aws_security_group" "allow_private" {
  name        = "${var.prefix}-allow_private"
  description = "Allow TLS inbound traffic and all outbound traffic"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.prefix}-allow_private"
  }
}

resource "aws_security_group" "allow_proxy" {
  name        = "${var.prefix}-allow_proxy"
  description = "Allow TLS inbound traffic and all outbound traffic"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.prefix}-allow_proxy"
  }
}

resource "aws_security_group" "allow_db" {
  name        = "${var.prefix}-allow_db"
  description = "Allow TLS inbound traffic and all outbound traffic"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.prefix}-allow_db"
  }
}

// security group 1 rules (public)

resource "aws_vpc_security_group_ingress_rule" "allow_tls_ipv4_public-a" {
  security_group_id = aws_security_group.allow_tls_public.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  ip_protocol       = "tcp"
  to_port           = 80
}

// added as the forwarding of ssh is done from a specific IP
resource "aws_vpc_security_group_ingress_rule" "allow_tls_ipv4_public-b" {
  security_group_id = aws_security_group.allow_tls_public.id
  cidr_ipv4         = "your_ip_address/32" # Replace with your actual IP address
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4_public-a" {
  security_group_id = aws_security_group.allow_tls_public.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4_public-b" {
  security_group_id = aws_security_group.allow_tls_public.id
  referenced_security_group_id          = aws_security_group.allow_private.id
  from_port = 80
  ip_protocol = "tcp"
  to_port = 80
}

// sg 2 rules (private)

resource "aws_vpc_security_group_ingress_rule" "allow_tls_ipv4_private-a" {
  security_group_id = aws_security_group.allow_private.id
  referenced_security_group_id          = aws_security_group.allow_tls_public.id
  from_port         = 80
  ip_protocol       = "tcp"
  to_port           = 80
}

// added as the forwarding of ssh is done from a specific IP
resource "aws_vpc_security_group_ingress_rule" "allow_tls_ipv4_private-b" {
  security_group_id = aws_security_group.allow_private.id
  referenced_security_group_id          = aws_security_group.allow_tls_public.id
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "allow_tls_ipv4_private-c" {
  security_group_id = aws_security_group.allow_private.id
  referenced_security_group_id          = aws_security_group.allow_tls_public.id
  from_port         = 5432
  ip_protocol       = "tcp"
  to_port           = 5432
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4_private-a" {
  security_group_id = aws_security_group.allow_private.id
  referenced_security_group_id          = aws_security_group.allow_proxy.id
  from_port         = 5432
  ip_protocol       = "tcp"
  to_port           = 5432
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4_private-b" {
  security_group_id = aws_security_group.allow_private.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port = 80
  ip_protocol = "tcp"
  to_port = 80
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4_private-c" {
  security_group_id = aws_security_group.allow_private.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port = 443
  ip_protocol = "tcp"
  to_port = 443
}

// sg 3 rules(proxy)

resource "aws_vpc_security_group_ingress_rule" "allow_tls_ipv4_proxy-a" {
  security_group_id = aws_security_group.allow_proxy.id
  referenced_security_group_id          = aws_security_group.allow_private.id
  from_port         = 5432
  ip_protocol       = "tcp"
  to_port           = 5432
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4_proxy-b" {
  security_group_id = aws_security_group.allow_proxy.id
  referenced_security_group_id          = aws_security_group.allow_db.id
  from_port         = 5432
  ip_protocol       = "tcp"
  to_port           = 5432
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4_proxy-c" {
  security_group_id = aws_security_group.allow_proxy.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}

// sg 4 rules (db)

resource "aws_vpc_security_group_ingress_rule" "allow_tls_ipv4_db-a" {
  security_group_id = aws_security_group.allow_db.id
  referenced_security_group_id          = aws_security_group.allow_proxy.id
  from_port         = 5432
  ip_protocol       = "tcp"
  to_port           = 5432
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4_db-a" {
  security_group_id = aws_security_group.allow_db.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}


resource "aws_db_subnet_group" "db_subnet_group_main" {
  name       = "main"
  subnet_ids = [
    aws_subnet.proxy-subnet-main-a.id, 
    aws_subnet.db-subnet-main-a.id
    ]

  tags = {
    Name = "${var.prefix}-db_subnet_group_main"
  }
}



