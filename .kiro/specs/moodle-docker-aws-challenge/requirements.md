# Requirements Document

## Introduction

This document covers only the deliverables that students must implement in the Moodle Docker AWS Challenge. The challenge is part of the DevOps course at ADS/UniFAAT and uses the AWS Learn Lab environment. The template repository already ships a functional Docker stack, health-check script, a `.gitignore`, and a documentation template. Of the four CI/CD workflows, three are delivered ready-to-run: `terraform-validate.yml`, `docker-lint.yml`, and `health-check.yml`. The fourth workflow, `terraform-plan.yml`, is a stub with `on: {}` and `if: false` containing `# TODO:` markers — it is not functional and must be implemented by the student. Students must implement: the Terraform infrastructure modules, the `docs/architecture-design.md` document, the `terraform-plan.yml` CI/CD workflow, and validate the Docker environment. Security practices are enforced across all deliverables.

## Glossary

- **Student**: the person completing and submitting the challenge
- **System**: the complete solution submitted by the Student, comprising all implemented deliverables
- **Terraform_Module**: one of three directories (`networking`, `compute`, `database`) under `terraform/modules/`, each containing `main.tf`, `variables.tf`, and `outputs.tf`
- **Networking_Module**: the Terraform module responsible for VPC, subnets, Internet Gateway, route tables, and security groups
- **Compute_Module**: the Terraform module responsible for the EC2 instance, key pair, IAM instance profile reference, and `user_data.sh`
- **Database_Module**: the Terraform module responsible for the RDS PostgreSQL instance and DB subnet group
- **Root_Module**: the top-level `terraform/` directory containing `versions.tf`, `main.tf`, `variables.tf`, and `outputs.tf`
- **User_Data_Script**: the `terraform/modules/compute/user_data.sh` file injected into the EC2 instance at boot
- **Architecture_Document**: the file `docs/architecture-design.md` produced by the Student from the template
- **Plan_Workflow**: the GitHub Actions workflow at `.github/workflows/terraform-plan.yml`
- **AWS_Learn_Lab**: the restricted AWS Academy environment used for the challenge; it prohibits creating IAM roles, IAM users, IAM instance profiles, Route 53 records, ACM certificates, and CloudFront distributions
- **LabRole**: the pre-existing IAM instance profile in AWS_Learn_Lab that must be referenced via a data source, never created as a resource
- **SG_EC2**: the AWS security group assigned to the EC2 instance
- **SG_RDS**: the AWS security group assigned to the RDS instance

---

## Requirements

### Requirement 1: Docker Environment Validation

**User Story:** As a student, I want to validate the Docker stack locally, so that I can confirm the Moodle application runs correctly before deploying to AWS.

#### Acceptance Criteria

1. WHEN the Student runs `docker compose up -d` from the `docker/` directory after copying `.env.example` to `.env`, THE System SHALL start both the `db` (PostgreSQL 15) and `moodle` containers without manual intervention beyond substituting placeholder passwords.
2. WHEN both containers are running, THE System SHALL make the Moodle interface accessible at `http://localhost:8080` and return HTTP 200.
3. WHILE the `moodle` container is starting, THE System SHALL wait for the `db` container to pass its health check (`pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}`, interval 30 s, timeout 10 s, retries 5, start\_period 30 s) before attempting to connect to the database.
4. WHEN the Student runs `docker compose restart` after initial setup, THE System SHALL preserve all Moodle data and database contents in the named volumes `db_data`, `moodle_data`, and `moodle_www`.
5. THE System SHALL map host port `8080` to container port `80` on the `moodle` service.
6. WHEN the Student copies `.env.example` to `.env` and replaces `changeme_strong_password` and `Admin1234!` with strong passwords, THE `docker-compose.yml` SHALL supply all credentials to the containers exclusively via `env_file: .env` (which loads the variables declared in `.env` into each container's environment), without containing any credential value as a literal string in the YAML file itself.
7. FOR ALL environment variable assignments in the `moodle` service's `environment:` block in `docker-compose.yml` whose names contain `PASSWORD`, `SECRET`, `KEY`, or `TOKEN`, the assigned value SHALL use Docker Compose variable interpolation syntax (`${VAR_NAME}`) and SHALL NOT be a literal string — this is an invariant: any credential-named field in the `environment:` block must reference a shell variable, never a hardcoded value; the `db` service meets this requirement by relying solely on `env_file` without an `environment:` block for credentials.

---

### Requirement 2: Terraform Repository Structure

**User Story:** As a student, I want to create the full Terraform directory structure, so that the CI/CD pipeline and evaluators can find and validate all required files.

#### Acceptance Criteria

1. THE Root_Module SHALL contain the files `versions.tf`, `main.tf`, `variables.tf`, and `outputs.tf` at path `terraform/`.
2. FOR ALL module names in `{networking, compute, database}`, THE Root_Module SHALL contain a subdirectory `terraform/modules/<module_name>/` with the files `main.tf`, `variables.tf`, and `outputs.tf` — this is an invariant: regardless of the module name sampled, the three required files must be present.
3. THE Compute_Module SHALL contain the additional file `terraform/modules/compute/user_data.sh`.
4. THE Root_Module's `versions.tf` SHALL declare `required_providers { aws = { source = "hashicorp/aws", version = "~> 5.0" } }` and `required_version = ">= 1.5"`.
5. THE Root_Module SHALL declare a `terraform.tfvars.example` file containing placeholder entries for `aws_region`, `ec2_public_key`, `db_username`, `db_password`, and `ssh_allowed_cidr` without real values.
6. WHEN `terraform fmt -check -recursive` is run in `terraform/`, THE Root_Module SHALL produce no formatting errors.
7. WHEN `terraform validate` is run in `terraform/` after `terraform init -backend=false`, THE Root_Module SHALL produce no validation errors.

---

### Requirement 3: Networking Module

**User Story:** As a student, I want to implement the networking Terraform module, so that all network resources for the Moodle deployment are provisioned correctly in AWS.

#### Acceptance Criteria

1. THE Networking_Module SHALL create an `aws_vpc` resource with CIDR `10.0.0.0/16`, `enable_dns_hostnames = true`, and `enable_dns_support = true`.
2. THE Networking_Module SHALL create three `aws_subnet` resources:
   - a public subnet with CIDR `10.0.1.0/24` in AZ `us-east-1a` and `map_public_ip_on_launch = true`
   - a private subnet with CIDR `10.0.2.0/24` in AZ `us-east-1a`
   - a private subnet with CIDR `10.0.3.0/24` in AZ `us-east-1b`
3. THE Networking_Module SHALL create an `aws_internet_gateway` resource attached to the VPC and an `aws_route_table` with a route `0.0.0.0/0 → Internet Gateway`, associated to the public subnet via `aws_route_table_association`.
4. THE Networking_Module SHALL create `SG_EC2` with ingress rule TCP port 80 from `0.0.0.0/0`, ingress rule TCP port 22 from `var.ssh_allowed_cidr`, and unrestricted egress.
5. THE Networking_Module SHALL create `SG_RDS` with ingress rule TCP port 5432 sourced only from `SG_EC2` using `security_groups = [<sg_ec2_id>]` and unrestricted egress.
6. FOR ALL ingress rules defined for port 5432 in the `SG_RDS` resource within the Networking_Module's `.tf` files, the rule SHALL declare `security_groups` as the traffic source attribute and SHALL NOT declare a `cidr_blocks` attribute — this is a code-level invariant verifiable by static inspection or automated test: no ingress block targeting `from_port = 5432` on the RDS security group may contain the key `cidr_blocks`.
7. THE Networking_Module's `outputs.tf` SHALL export at minimum: `vpc_id`, `public_subnet_id`, `private_subnet_ids` (the two private subnet IDs), `sg_ec2_id`, and `sg_rds_id`.
8. THE Networking_Module's `variables.tf` SHALL declare `ssh_allowed_cidr` as `type = string`, `default = "0.0.0.0/0"`, with a `description` containing an explicit security warning recommending restriction to the student's own IP (`/32`) in production.

---

### Requirement 4: Compute Module

**User Story:** As a student, I want to implement the compute Terraform module, so that an EC2 instance running Moodle is provisioned automatically on first boot.

#### Acceptance Criteria

1. THE Compute_Module SHALL create an `aws_instance` resource of type `t3.medium`, placed in the public subnet, with `vpc_security_group_ids = [var.sg_ec2_id]`.
2. THE Compute_Module SHALL resolve the AMI ID using a `data "aws_ami"` data source with `owners = ["amazon"]` and a name filter matching `al2023-ami-*-x86_64`, selecting the most recent result — the AMI ID SHALL NOT be hardcoded.
3. THE Compute_Module SHALL reference `LabRole` via `data "aws_iam_instance_profile" { name = "LabRole" }` and assign `iam_instance_profile = data.aws_iam_instance_profile.lab_role.name` to the instance — no `resource "aws_iam_role"`, `resource "aws_iam_role_policy"`, `resource "aws_iam_user"`, or `resource "aws_iam_instance_profile"` blocks SHALL exist anywhere in the Terraform code.
4. THE Compute_Module SHALL create an `aws_key_pair` resource using `var.ec2_public_key` and assign it to the EC2 instance.
5. THE Compute_Module SHALL inject `User_Data_Script` into the instance via `user_data = templatefile("${path.module}/user_data.sh", { ... })` where the template variables map includes the RDS connection parameters (`db_host`, `db_port`, `db_name`, `db_username`, `db_password`) and the Moodle initialisation parameters (`moodle_username`, `moodle_password`, `moodle_site_name`), all sourced from the Compute_Module's input variables; the Root_Module SHALL supply the RDS parameters by passing the Database_Module's outputs (`rds_endpoint`, `db_name`, `db_username`, `db_password`) as inputs to the Compute_Module, establishing the dependency chain Database_Module → Root_Module → Compute_Module → User_Data_Script.
6. THE Compute_Module's `variables.tf` SHALL declare `ec2_public_key` as `type = string`, `sensitive = true`, with no `default` value.
7. THE Compute_Module's `outputs.tf` SHALL export `ec2_public_dns` (the public DNS name of the EC2 instance).

---

### Requirement 5: User Data Script

**User Story:** As a student, I want to write a user data script for the EC2 instance, so that Docker and Moodle start automatically on first boot without manual SSH configuration.

#### Acceptance Criteria

1. WHEN the EC2 instance boots for the first time, THE User_Data_Script SHALL install Docker Engine 24 or later using `dnf` (Amazon Linux 2023 package manager).
2. WHEN Docker Engine is installed, THE User_Data_Script SHALL install Docker Compose v2 as a Docker CLI plugin (not the standalone v1 binary).
3. WHEN Docker is installed, THE User_Data_Script SHALL enable and start the Docker service using `systemctl enable docker` and `systemctl start docker`.
4. THE User_Data_Script SHALL create a `docker-compose.yml` file at `/opt/moodle/docker-compose.yml` defining a **single-service Moodle stack** (no local PostgreSQL service) where the Moodle service listens on host port 80; the following environment variables SHALL be injected into the compose file via `templatefile()` arguments: database connection variables (`MOODLE_DATABASE_TYPE` fixed to `pgsql`, `MOODLE_DATABASE_HOST`, `MOODLE_DATABASE_PORT_NUMBER`, `MOODLE_DATABASE_NAME`, `MOODLE_DATABASE_USER`, `MOODLE_DATABASE_PASSWORD`) sourced from the RDS endpoint and credentials provided at Terraform apply time, and Moodle initialisation variables (`MOODLE_USERNAME`, `MOODLE_PASSWORD`, `MOODLE_SITE_NAME`) sourced from Terraform input variables — no sensitive value SHALL be written as a literal string in any `.tf` file or in `user_data.sh`.
5. WHEN the `/opt/moodle/docker-compose.yml` file is created and the database connection variables are populated, THE User_Data_Script SHALL execute `docker compose up -d` from the `/opt/moodle/` directory to start the Moodle service.
6. FOR ALL executions of User_Data_Script on a fresh Amazon Linux 2023 instance, the script SHALL be idempotent — running it twice SHALL leave the system in the same state as running it once (idempotence property: `f(x) = f(f(x))`).

---

### Requirement 6: Database Module

**User Story:** As a student, I want to implement the database Terraform module, so that a private RDS PostgreSQL instance is provisioned for Moodle's data persistence.

#### Acceptance Criteria

1. THE Database_Module SHALL create an `aws_db_subnet_group` resource covering the two private subnets in AZs `us-east-1a` and `us-east-1b`.
2. THE Database_Module SHALL create an `aws_db_instance` resource with `engine = "postgres"`, `engine_version = "15"`, `instance_class = "db.t3.micro"`, `allocated_storage = 20`, `publicly_accessible = false`, and `skip_final_snapshot = true`.
3. THE Database_Module SHALL assign `SG_RDS` to the `aws_db_instance` via `vpc_security_group_ids`.
4. THE Database_Module's `variables.tf` SHALL declare `db_username` as `type = string`, `sensitive = true`, with no `default` value.
5. THE Database_Module's `variables.tf` SHALL declare `db_password` as `type = string`, `sensitive = true`, with no `default` value.
6. IF `publicly_accessible` is set to `true` in the `aws_db_instance`, THEN THE System SHALL fail — this invariant must hold: the value of `publicly_accessible` in the final Terraform state SHALL always equal `false`.
7. THE Database_Module's `outputs.tf` SHALL export `rds_endpoint` (the connection endpoint of the RDS instance).

---

### Requirement 7: Root Module and Outputs

**User Story:** As a student, I want to wire the three modules together in the root Terraform module, so that the full infrastructure can be provisioned with a single `terraform apply`.

#### Acceptance Criteria

1. THE Root_Module's `main.tf` SHALL instantiate all three modules (`networking`, `compute`, `database`) and pass the required inter-module values (e.g., subnet IDs, security group IDs) as module inputs.
2. THE Root_Module's `outputs.tf` SHALL export `ec2_public_dns`, `rds_endpoint`, and `vpc_id` sourced from the respective module outputs.
3. THE Root_Module's `variables.tf` SHALL declare `aws_region` (default `"us-east-1"`), `ec2_public_key` (sensitive, no default), `db_username` (sensitive, no default), `db_password` (sensitive, no default), and `ssh_allowed_cidr` (default `"0.0.0.0/0"`); `ssh_allowed_cidr` SHALL be passed as an input to the `networking` module (not to the `compute` module).
4. THE Root_Module SHALL NOT contain any resource blocks of types `aws_iam_role`, `aws_iam_role_policy`, `aws_iam_user`, `aws_iam_instance_profile`, `aws_route53_*`, `aws_acm_*`, or `aws_cloudfront_*` anywhere in the Terraform code tree — this is an invariant across all files.

---

### Requirement 8: Architecture Document

**User Story:** As a student, I want to produce a completed architecture document, so that evaluators can assess my technical understanding of the solution.

#### Acceptance Criteria

1. THE Student SHALL create the file `docs/architecture-design.md` as a copy of `docs/architecture-design-template.md` with all `<!-- TODO: ... -->` blocks replaced by real content.
2. THE Architecture_Document SHALL contain all seven required section headings as exact lines: `## Visão Geral`, `## Diagrama de Arquitetura`, `## Decisões de Design`, `## Componentes`, `## Segurança`, `## Escalabilidade`, and `## Custo Estimado`.
3. THE Architecture_Document's Diagrama de Arquitetura section SHALL depict: the VPC with its CIDR, the public subnet hosting the EC2 `t3.medium` instance, two private subnets (AZs `us-east-1a` and `us-east-1b`) hosting the RDS `db.t3.micro` instance, the Internet Gateway, the public Route Table, `SG_EC2` (ports 80 and 22), `SG_RDS` (port 5432, source `SG_EC2`), and the access flow Internet → IGW → EC2 → RDS.
4. THE Architecture_Document's Decisões de Design section SHALL provide real technical justifications for each design choice — the section SHALL NOT contain any `<!-- TODO: -->` markers or template placeholder text.
5. THE Architecture_Document's Custo Estimado section SHALL include a table with line items for EC2 `t3.medium`, RDS `db.t3.micro` with 20 GB SSD, EBS storage, and data transfer, each with a USD/month estimate, plus a link to the AWS Pricing Calculator estimate that generated those values.
6. IF `docs/architecture-design.md` is absent from the submitted repository, THEN THE System SHALL be automatically disqualified from evaluation regardless of scores in other categories — the file's presence is an eliminatory prerequisite.
7. FOR ALL required section headings in `{## Visão Geral, ## Diagrama de Arquitetura, ## Decisões de Design, ## Componentes, ## Segurança, ## Escalabilidade, ## Custo Estimado}`, the Architecture_Document SHALL contain that heading as an exact line — this is an invariant: the set of headings present in the file must be a superset of the required set.

---

### Requirement 9: Terraform Plan Workflow

**User Story:** As a student, I want to implement the `terraform-plan.yml` workflow, so that the CI/CD pipeline can run `terraform plan` against real AWS credentials on demand.

#### Acceptance Criteria

1. THE Plan_Workflow SHALL be triggered exclusively by `workflow_dispatch`.
2. THE Plan_Workflow SHALL execute the following steps in order: checkout (`actions/checkout@v4`), configure AWS credentials (`aws-actions/configure-aws-credentials@v4`), setup Terraform (`hashicorp/setup-terraform@v3`), `terraform init` in `working-directory: terraform`, and `terraform plan -out=tfplan` in `working-directory: terraform`.
3. THE Plan_Workflow's configure-AWS-credentials step SHALL pass `aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}`, `aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}`, `aws-session-token: ${{ secrets.AWS_SESSION_TOKEN }}`, and `aws-region: us-east-1`.
4. THE Plan_Workflow SHALL require the repository secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and `AWS_SESSION_TOKEN` to be configured before the workflow can succeed — `AWS_SESSION_TOKEN` is mandatory because AWS_Learn_Lab issues STS temporary credentials.
5. WHEN the Plan_Workflow runs, every `run:` step SHALL have a non-empty `name:` field — this is an invariant across all workflow files: for all steps containing a `run:` key, the `name:` key must be present and non-empty (round-trip property validated by the existing test suite).

---

### Requirement 10: Security Practices

**User Story:** As a student, I want to apply security best practices throughout the solution, so that the submission demonstrates least-privilege principles and safe credential handling.

#### Acceptance Criteria

1. THE System SHALL NOT contain any credential value (passwords, tokens, access keys, private key content) as a literal string in any file tracked by Git — this is an invariant across all versioned files.
2. THE Networking_Module SHALL configure `SG_RDS` so that the ingress rule for port 5432 uses `security_groups = [<sg_ec2_id>]` as the source, never `cidr_blocks = ["0.0.0.0/0"]` or any open CIDR.
3. WHILE the Terraform variable `ssh_allowed_cidr` retains its default of `0.0.0.0/0`, THE Networking_Module's `variables.tf` SHALL include in the variable's `description` an explicit warning that `0.0.0.0/0` is insecure and that the student must restrict it to their own public IP (`/32`) in production.
4. THE Database_Module SHALL set `publicly_accessible = false` on the `aws_db_instance` resource.
5. THE Root_Module and all Terraform_Modules SHALL reference `LabRole` only via `data "aws_iam_instance_profile"` and SHALL NOT declare any `resource "aws_iam_role"`, `resource "aws_iam_role_policy"`, `resource "aws_iam_user"`, or `resource "aws_iam_instance_profile"` blocks.
6. THE Compute_Module SHALL declare `ec2_public_key` with `sensitive = true` and no `default`.
7. THE Database_Module SHALL declare `db_username` and `db_password` each with `sensitive = true` and no `default`.
8. THE System's `.env` real file, `*.tfvars`, `terraform.tfstate`, `terraform.tfstate.backup`, `*.pem`, `*.key`, and `id_rsa` SHALL be covered by `.gitignore` patterns so that `git check-ignore` returns exit code 0 for each — this is an invariant: for all filenames matching those patterns, `git check-ignore` must confirm the file is ignored.
9. WHERE a remote Terraform backend is used, THE Root_Module's `backend.tf` (if present) SHALL configure S3 with `encrypt = true` and a DynamoDB table for state locking; WHERE no remote backend is configured, the student SHALL rely on the local default backend and ensure `terraform.tfstate` is never committed.
