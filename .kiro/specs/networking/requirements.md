# Networking Module Requirements

## VPC

WHEN the networking module is applied
THE SYSTEM SHALL create a VPC with CIDR 10.0.0.0/16, DNS support and DNS hostnames enabled

## Subnets

WHEN the networking module is applied
THE SYSTEM SHALL create 2 public subnets in us-east-1a and us-east-1b with CIDRs 10.0.1.0/24 and 10.0.2.0/24

WHEN the networking module is applied
THE SYSTEM SHALL create 2 private subnets in us-east-1a and us-east-1b with CIDRs 10.0.3.0/24 and 10.0.4.0/24

WHEN a resource is launched in a public subnet
THE SYSTEM SHALL assign a public IP automatically via map_public_ip_on_launch

## Internet Gateway and Routing

WHEN the networking module is applied
THE SYSTEM SHALL attach an Internet Gateway to the VPC

WHEN a route table is created for public subnets
THE SYSTEM SHALL add a default route 0.0.0.0/0 pointing to the Internet Gateway and associate it with both public subnets

## Security Groups

WHEN sg-app is evaluated for inbound traffic on port 80
THE SYSTEM SHALL allow TCP 80 from 0.0.0.0/0

WHEN sg-app is evaluated for inbound traffic on port 22
THE SYSTEM SHALL allow TCP 22 only from var.ssh_allowed_cidr

WHEN sg-db is evaluated for inbound traffic on port 5432
THE SYSTEM SHALL allow TCP 5432 only from sg-app via security_groups reference, not a CIDR block

## Constraints

WHEN no value is supplied for ssh_allowed_cidr
THE SYSTEM SHALL refuse to plan, as the variable has no default

WHEN any IAM resource is requested from this module
THE SYSTEM SHALL not create it; IAM is out of scope for the networking module

## Outputs

WHEN the module is consumed by a root module
THE SYSTEM SHALL expose vpc_id, public_subnet_ids, public_subnet_id, private_subnet_ids, ec2_security_group_id, and rds_security_group_id
