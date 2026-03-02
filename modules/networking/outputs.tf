output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_id" {
  value = aws_subnet.public-subnet-main-a.id
}

output "private_subnet_id" {
  value = aws_subnet.private-subnet-main-a.id
}

output "proxy_subnet_id" {
  value = aws_subnet.proxy-subnet-main-a.id
}

output "db_subnet_id" {
  value = aws_subnet.db-subnet-main-a.id
}

output "db_subnet_group_id" {
    value = aws_db_subnet_group.db_subnet_group_main.id
}

output "db_subnet_group_name" {
    value = aws_db_subnet_group.db_subnet_group_main.name
}

output "public_security_group_id" {
    value = aws_security_group.allow_tls_public.id
  
}

output "private_security_group_id" {
    value = aws_security_group.allow_private.id
  
}

output "proxy_security_group_id" {
    value = aws_security_group.allow_proxy.id
  
}

output "db_security_group_id" {
    value = aws_security_group.allow_db.id
  
}