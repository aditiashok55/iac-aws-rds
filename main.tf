# create test vpc
# resource "aws_vpc" "main-test" {
#   cidr_block = "10.0.0.0/16"
#   tags = {
#     Name = "testing-main"
#   }
# }

module "compute" {
    region = var.region
    prefix = var.prefix
    source = "./modules/compute"

}