# Networking Module Tasks

- [x] Create `variables.tf` with project_name, vpc_cidr, subnet CIDRs, availability_zones, ssh_allowed_cidr (no default)
- [x] Create `main.tf`: VPC, 2 public subnets, 2 private subnets, IGW, public route table + associations, sg-app, sg-db
- [x] Verify sg-db ingress uses security_groups reference, not cidr_blocks
- [x] Create `outputs.tf`: vpc_id, public_subnet_ids, public_subnet_id, private_subnet_ids, ec2_security_group_id, rds_security_group_id
- [x] Run `terraform fmt -recursive` and confirm no files changed
- [ ] Run `terraform init && terraform validate` against a live AWS Learn Lab session
- [ ] Confirm `terraform plan` produces 12 resources with no errors
