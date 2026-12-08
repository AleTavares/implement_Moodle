from diagrams import Cluster, Diagram, Edge
from diagrams.aws.compute import EC2
from diagrams.aws.database import RDS
from diagrams.aws.network import VPC, InternetGateway, RouteTable
from diagrams.aws.security import IAMRole
from diagrams.onprem.network import Internet

with Diagram("Moodle na AWS", filename="docs/img/architecture", outformat="png", show=False, direction="LR"):
    internet = Internet("Internet")
    with Cluster("VPC 10.0.0.0/16"):
        VPC("VPC")
        igw = InternetGateway("IGW")
        rt = RouteTable("RT 0.0.0.0/0")
        with Cluster("Publica 10.0.1.0/24 (1a)\nSG EC2: 80, 22"):
            ec2 = EC2("EC2 t3.medium")
        with Cluster("Privada 10.0.2.0/24 (1a)\nSG RDS: 5432 <- SG EC2"):
            rds = RDS("RDS PG15 db.t3.micro")
        with Cluster("Privada 10.0.3.0/24 (1b)\nDB subnet group (2a AZ)"):
            RDS("standby (sem Multi-AZ)")
    role = IAMRole("LabRole")
    internet >> igw >> rt >> ec2 >> Edge(label="5432") >> rds
    role - ec2
