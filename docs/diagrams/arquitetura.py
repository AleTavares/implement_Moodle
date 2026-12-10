"""
Diagrama de arquitetura do Moodle na AWS — "diagrama como código".

Gera docs/img/arquitetura.png a partir do que está declarado em terraform/
(VPC, subnets, IGW, route table, security groups, EC2, RDS e LabInstanceProfile),
usando a biblioteca Python `diagrams` com os ícones oficiais da AWS.
Spec: .kiro/specs/docs-arquitetura/

Pré-requisitos (terminal WSL/bash):
  - Graphviz instalado (programa `dot`): sudo apt install graphviz
  - venv FORA do repositório, para não versionar nem sincronizar no OneDrive:
      python3 -m venv ~/.venvs/diagrams
      ~/.venvs/diagrams/bin/pip install diagrams

Como regenerar a imagem (a partir da raiz do repositório):
  ~/.venvs/diagrams/bin/python docs/diagrams/arquitetura.py

Se a arquitetura mudar, edite este script e rode-o de novo; não edite o PNG à mão.
Não altere docs/img/diagrama.png: é o exemplo que veio com o template.
"""

from pathlib import Path

from diagrams import Cluster, Diagram, Edge
from diagrams.aws.compute import EC2
from diagrams.aws.database import RDSPostgresqlInstance
from diagrams.aws.network import InternetGateway, PrivateSubnet, RouteTable
from diagrams.aws.security import IAMRole
from diagrams.onprem.client import Users

# Caminho de saída calculado a partir deste arquivo: funciona de qualquer pasta.
# O `diagrams` acrescenta a extensão (.png) sozinho.
SAIDA = Path(__file__).resolve().parent.parent / "img" / "arquitetura"

# Atributos do Graphviz: espaçamento maior e fontes legíveis
GRAFO = {
    "fontsize": "22",
    "nodesep": "0.9",
    "ranksep": "1.3",
    "pad": "0.6",
    "splines": "spline",
}
CLUSTER_FONTE = {"fontsize": "13"}

with Diagram(
    "Moodle no AWS Learn Lab (us-east-1)",
    filename=str(SAIDA),
    outformat="png",
    show=False,
    direction="LR",
    graph_attr=GRAFO,
    node_attr={"fontsize": "12"},
    edge_attr={"fontsize": "12"},
):
    usuario = Users("Usuário\n(navegador)")

    with Cluster("AWS Cloud — us-east-1", graph_attr=CLUSTER_FONTE):
        perfil = IAMRole("LabInstanceProfile\n(data source)")

        with Cluster("VPC 10.0.0.0/16", graph_attr=CLUSTER_FONTE):
            igw = InternetGateway("Internet Gateway")
            rota = RouteTable("Route Table pública\n0.0.0.0/0 → IGW")

            with Cluster(
                "Subnet pública 10.0.1.0/24 — us-east-1a", graph_attr=CLUSTER_FONTE
            ):
                with Cluster(
                    "SG EC2\nentrada: 80 de 0.0.0.0/0 | 22 só do IP autorizado (/32)\n"
                    "saída: todo o tráfego",
                    graph_attr=CLUSTER_FONTE,
                ):
                    ec2 = EC2("EC2 t3.medium\nAmazon Linux 2023\nDocker + Moodle 4.1")

            with Cluster(
                "DB subnet group (subnets privadas em 2 AZs)", graph_attr=CLUSTER_FONTE
            ):
                privada_a = PrivateSubnet("Subnet privada\n10.0.2.0/24\nus-east-1a")
                privada_b = PrivateSubnet("Subnet privada\n10.0.3.0/24\nus-east-1b")

                with Cluster(
                    "SG RDS\nentrada: 5432 só a partir do SG da EC2",
                    graph_attr=CLUSTER_FONTE,
                ):
                    rds = RDSPostgresqlInstance(
                        "RDS PostgreSQL 15\ndb.t3.micro · 20 GB\nsem acesso público"
                    )

    # Fluxo de uma requisição: Internet → IGW → Route Table → EC2 → RDS
    usuario >> Edge(label="HTTP :80") >> igw >> rota
    rota >> Edge(label="HTTP :80") >> ec2
    ec2 >> Edge(label="PostgreSQL :5432") >> rds

    # O RDS fica numa das subnets do grupo (Single-AZ): ligação sem seta
    privada_a - Edge(style="dotted") - rds
    privada_b - Edge(style="dotted") - rds

    # A EC2 recebe a LabRole por meio do instance profile do Lab
    perfil >> Edge(label="instance profile", style="dashed") >> ec2
