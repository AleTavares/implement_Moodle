# Networking Module Design

## Architecture

```
VPC 10.0.0.0/16
├── public-1  10.0.1.0/24  us-east-1a  ──┐
├── public-2  10.0.2.0/24  us-east-1b  ──┤── route table → IGW → internet
├── private-1 10.0.3.0/24  us-east-1a
└── private-2 10.0.4.0/24  us-east-1b
```

## Resources

| Resource | Name pattern | Key attributes |
|---|---|---|
| `aws_vpc` | `{project}-vpc` | `10.0.0.0/16`, DNS on |
| `aws_subnet` public ×2 | `{project}-public-{1,2}` | `map_public_ip_on_launch = true` |
| `aws_subnet` private ×2 | `{project}-private-{1,2}` | no public IP |
| `aws_internet_gateway` | `{project}-igw` | attached to VPC |
| `aws_route_table` | `{project}-public-rt` | `0.0.0.0/0 → IGW` |
| `aws_route_table_association` ×2 | — | links public subnets to route table |
| `aws_security_group` app | `{project}-sg-app` | ingress 80/0.0.0.0/0, 22/var.ssh_allowed_cidr |
| `aws_security_group` db | `{project}-sg-db` | ingress 5432/sg-app only |

## Variables

| Variable | Type | Default | Required |
|---|---|---|---|
| `project_name` | string | — | yes |
| `vpc_cidr` | string | `10.0.0.0/16` | no |
| `public_subnet_cidrs` | list(string) | `["10.0.1.0/24","10.0.2.0/24"]` | no |
| `private_subnet_cidrs` | list(string) | `["10.0.3.0/24","10.0.4.0/24"]` | no |
| `availability_zones` | list(string) | `["us-east-1a","us-east-1b"]` | no |
| `ssh_allowed_cidr` | string | — | yes |

## Outputs

| Output | Source |
|---|---|
| `vpc_id` | `aws_vpc.main.id` |
| `public_subnet_ids` | `aws_subnet.public[*].id` |
| `public_subnet_id` | `aws_subnet.public[0].id` |
| `private_subnet_ids` | `aws_subnet.private[*].id` |
| `ec2_security_group_id` | `aws_security_group.app.id` |
| `rds_security_group_id` | `aws_security_group.db.id` |

## AWS Learn Lab Constraints

- No `aws_iam_*` resources; the LabRole is consumed via data source in the compute module.
- No Route 53, ACM, or CloudFront resources.
- Credentials are temporary STS tokens; `aws_session_token` is mandatory.
