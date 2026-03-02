variable "region" {
  type = string 
  description = "The AWS region to deploy networking resources in"
  default = "eu-central-1"
}

variable "prefix" {
  type = string
  default = "adi-test"
}

variable "db_master_username" {
  type = string
  description = "The master username for the RDS cluster"
  default = "dbmaster"
}

variable "db_master_password" {
  type = string
  description = "The master password for the RDS cluster"
  default = "must_be_eight_characters"
}