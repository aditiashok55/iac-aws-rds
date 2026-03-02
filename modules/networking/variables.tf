variable "region" {
  type = string 
  description = "The AWS region to deploy networking resources in"
  default = "eu-central-1"
}

variable "prefix" {
  type = string
  default = "adi-test"
}