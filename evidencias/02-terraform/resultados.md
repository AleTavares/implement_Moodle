# Evidências — Terraform
Data: 04/12/2026

## terraform fmt -check -recursive
EXIT: 0 — todos os arquivos formatados corretamente

## terraform validate
Resultado: Success! The configuration is valid.
EXIT: 0

## Estrutura de módulos
terraform/
├── main.tf ✅ (instancia 3 módulos)
├── variables.tf ✅ (13 variáveis, 4 sem default, todas sensitive marcadas)
├── outputs.tf ✅ (ec2_public_dns, rds_endpoint, vpc_id, moodle_url, ssh_command)
├── versions.tf ✅ (terraform >= 1.5, provider aws ~> 5.0)
├── terraform.tfvars.example ✅
├── backend.tf.example ✅
└── modules/
    ├── networking/ (main.tf, variables.tf, outputs.tf) ✅
    ├── compute/   (main.tf, variables.tf, outputs.tf, user_data.sh) ✅
    └── database/  (main.tf, variables.tf, outputs.tf) ✅

## Recursos na AWS (do terraform.tfstate — 17 entradas)
- aws_vpc: vpc-04f1919e69c65b8cc, 10.0.0.0/16, available
- aws_subnet pública: 10.0.1.0/24, us-east-1a, map_public=true
- aws_subnet privada A: 10.0.2.0/24, us-east-1a
- aws_subnet privada B: 10.0.3.0/24, us-east-1b
- aws_internet_gateway: criado
- aws_route_table + association: criados
- aws_security_group EC2: portas 80 (0.0.0.0/0) e 22 (187.0.235.86/32)
- aws_security_group RDS: porta 5432 somente do SG EC2
- aws_key_pair: moodle-challenge-key
- aws_instance: i-00c02a315fdea5de2, t3.medium, running
- aws_db_instance: moodle-challenge-db, postgres 15.17, available
- aws_db_subnet_group: 2 AZs
- aws_db_parameter_group: rds.force_ssl=0

## Moodle na EC2 (confirmado via SSM)
- Container docker-moodle-1: Up, porta 80:80
- PHP: 8.1.34
- Moodle: 4.1.22+ (Build: 20251212)
- wwwroot: http://ec2-44-203-244-81.compute-1.amazonaws.com ✅
- dbhost: moodle-challenge-db.co19khhgwqgm.us-east-1.rds.amazonaws.com ✅
- pg_isready: accepting connections ✅

---

## Capturas de tela (08/12/2026)

Comandos executados no WSL (Ubuntu), na pasta `terraform/`, com Terraform v1.16.4.
Os dois comandos apenas leem o arquivo de estado local e não acessam a AWS.

### C12 — Recursos registrados no estado (substituto da saída do apply)
![terraform state list](../prints/C12-terraform-state-list.png)

A saída original do `terraform apply` não foi guardada e não pode ser gerada de novo
sem executar outro `apply`. Como substituto, o `terraform state list` mostra os
**14 recursos gerenciados** registrados no `terraform.tfstate` (de 29/11/2026), o mesmo
número do "Apply complete! Resources: 14 added". Além deles, o estado tem 3 data
sources, que são só leitura.

### C13 — terraform output
![terraform output](../prints/C13-terraform-output.png)

Os 5 outputs raiz são exportados: `ec2_public_dns`, `moodle_url`, `rds_endpoint`,
`ssh_command` e `vpc_id`.
Os valores refletem o estado gravado em 29/11/2026. O DNS mostrado
(`ec2-44-211-57-122`) é de uma sessão anterior do Learner Lab. O DNS atual da mesma
instância está em `06-aws/resultados.md`.
