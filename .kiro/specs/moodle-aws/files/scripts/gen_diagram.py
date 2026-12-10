from diagrams import Cluster, Diagram, Edge
from diagrams.aws.compute import EC2
from diagrams.aws.database import RDS
from diagrams.aws.network import VPC, InternetGateway, PrivateSubnet, PublicSubnet, RouteTable
from diagrams.aws.security import IAMRole
from diagrams.onprem.network import Internet

GRAPH = {"nodesep": "0.9", "ranksep": "1.4", "pad": "0.5", "splines": "spline"}

with Diagram("Moodle na AWS (us-east-1)", filename="docs/img/architecture", outformat="png", show=False, direction="LR", graph_attr=GRAPH):
    internet = Internet("Internet")
    role = IAMRole("LabRole\n(LabInstanceProfile)")
    with Cluster("VPC 10.0.0.0/16"):
        VPC("VPC")
        igw = InternetGateway("Internet Gateway")
        rt = RouteTable("Route Table publica\n0.0.0.0/0 -> IGW")
        with Cluster("Subnet publica 10.0.1.0/24 (us-east-1a)"):
            with Cluster("Security Group EC2\n80/tcp de 0.0.0.0/0 | 22/tcp de ssh_allowed_cidr"):
                ec2 = EC2("EC2 t3.micro\nAmazon Linux 2023\nDocker + Moodle")
        with Cluster("Subnet publica 10.0.4.0/24 (us-east-1b)"):
            PublicSubnet("sem instancia\n(reserva ALB / 2a instancia)")
        with Cluster("DB subnet group (2 AZs)"):
            with Cluster("Subnet privada 10.0.2.0/24 (us-east-1a)"):
                with Cluster("Security Group RDS\n5432/tcp somente do SG EC2"):
                    rds = RDS("RDS PostgreSQL 15\ndb.t3.micro\nSingle-AZ")
            with Cluster("Subnet privada 10.0.3.0/24 (us-east-1b)"):
                PrivateSubnet("sem instancia\n(exigida pelo subnet group)")
    internet >> Edge(label="HTTP 80") >> igw >> rt >> ec2 >> Edge(label="5432") >> rds
    role >> Edge(style="dashed", label="instance profile") >> ec2
