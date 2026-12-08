# Evidências — AWS
Data: 04/12/2026

## Identidade AWS
Account: 699208406866
Role: voclabs (Learner Lab)
Usuário: Daniel_Tavares

## EC2
Instance ID: i-00c02a315fdea5de2
State: running
Type: t3.medium
DNS: ec2-44-203-244-81.compute-1.amazonaws.com
IP: 44.203.244.81
SSM: Online (versão mais recente)
IAM Profile: LabInstanceProfile

## RDS
Identifier: moodle-challenge-db
Status: available
Engine: postgres 15.17
Class: db.t3.micro
Storage: 20 GB gp2
Endpoint: moodle-challenge-db.co19khhgwqgm.us-east-1.rds.amazonaws.com:5432
PubliclyAccessible: false
MultiAZ: false

## VPC
ID: vpc-04f1919e69c65b8cc
CIDR: 10.0.0.0/16
DNS Hostnames: true (enable_dns_hostnames)

## Subnets
Pública:   10.0.1.0/24, us-east-1a, map_public=true
Privada A: 10.0.2.0/24, us-east-1a, map_public=false
Privada B: 10.0.3.0/24, us-east-1b, map_public=false

---

## Verificação de 08/12/2026 (AWS CLI, somente leitura)

Consultas feitas com credenciais temporárias do Learner Lab (role `voclabs`), usando
apenas comandos `describe`, que não alteram recursos. Nenhum recurso foi criado,
alterado ou reiniciado.

Observação: a EC2 recebeu um novo IP público quando a sessão do Learner Lab foi
reiniciada. O DNS atual é `ec2-100-58-162-112.compute-1.amazonaws.com`. Os DNS
`ec2-44-203-244-81` (04/12) e `ec2-44-211-57-122` (29/11) são de sessões anteriores
da mesma instância (`i-00c02a315fdea5de2`).

### C3 — EC2 running
![EC2 em execução](../prints/C3-ec2-running.png)

`aws ec2 describe-instances --instance-ids i-00c02a315fdea5de2`
Estado: **running**, tipo `t3.medium`, AZ `us-east-1a`, DNS público visível.

### C4 — RDS available
![RDS disponível](../prints/C4-rds-available.png)

`aws rds describe-db-instances --db-instance-identifier moodle-challenge-db`
Status: **available**, PostgreSQL 15.17, `db.t3.micro`, `PubliclyAccessible: False`.

### C14 — VPC e subnets
![VPC e subnets](../prints/C14-vpc-subnets.png)

VPC `moodle-challenge-vpc` (`10.0.0.0/16`, available) com 3 subnets: pública
`10.0.1.0/24` (us-east-1a) e privadas `10.0.2.0/24` (us-east-1a) e `10.0.3.0/24`
(us-east-1b). As subnets privadas estão em 2 AZs diferentes.

### C15 — Security Groups
![Security Groups](../prints/C15-security-groups.png)

- `moodle-challenge-sg-ec2`: TCP 80 de `0.0.0.0/0` e TCP 22 apenas de um IP `/32`.
- `moodle-challenge-sg-rds`: TCP 5432 apenas do SG `moodle-challenge-sg-ec2`.

O IP de origem do SSH foi mascarado na captura. A lista de regras foi gerada a partir
da saída JSON do `aws ec2 describe-security-groups`, formatada por um script.
