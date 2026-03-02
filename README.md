# AWS Connecting to DB securely Architecture

> A production-ready, security-hardened AWS network architecture implementing subnet isolation, RDS Proxy, and layered access controls — designed for scalable and secure cloud deployments.

---

## Architecture Overview

![AWS VPC Architecture](./architecture/archi_diagram.jpeg)

The infrastructure follows a **multi-tier VPC design** within a single AWS Cloud environment, separating concerns across four dedicated subnets. This approach enforces the principle of least privilege at the network level and ensures that database resources are never directly exposed to the internet.

---

## Architecture Components

### 🌐 Internet Gateway & NAT Gateway
| Component | Purpose |
|---|---|
| **Internet Gateway** | Entry point for all inbound public traffic into the VPC |
| **NAT Gateway** | Allows instances in private subnets to initiate outbound internet connections without being directly reachable from the internet |

---

### 📦 Subnet Structure

#### 1. Public Subnet (Subnet 1)
- Hosts the application/compute layer (EC2 instances)
- Directly associated with **Route Table 1**, which routes traffic through the Internet Gateway
- Protected by **Security Group 1** — restricts inbound traffic to necessary ports only (e.g., 443, 80)
- The only subnet with a direct route to the Internet Gateway

#### 2. Private Subnet (Subnet 2)
- Hosts backend compute instances that should not be directly internet-accessible
- Associated with **Route Table 2**, which routes outbound traffic through the NAT Gateway
- Protected by **Security Group 2** — only accepts traffic originating from the Public Subnet
- Communicates with the Proxy Subnet for all database interactions

#### 3. Proxy Subnet
- Contains the **Amazon RDS Proxy**
- Acts as a connection pooler and intermediary between application instances and the database
- Reduces database connection overhead and improves resilience during traffic spikes
- Protected by a dedicated **Proxy Security Group** — only accepts connections from Security Group 2

#### 4. DB Subnet
- Fully isolated subnet with **no route to the internet**
- Hosts the **Amazon RDS Database** instance(s)
- Protected by a **DB Security Group** — exclusively allows inbound traffic from the RDS Proxy Security Group
- Ensures the database is never directly reachable from application layers or the internet

---

## Traffic Flow

```
Internet
   │
   ▼
Internet Gateway
   │
   ├──▶ Public Subnet (Subnet 1)  ──▶  Route Table 1
   │         EC2 Instance
   │         Security Group 1
   │
   ▼
Private Subnet (Subnet 2)  ──▶  Route Table 2 (via NAT Gateway for egress)
      EC2 Instance
      Security Group 2
         │
         ▼
   Proxy Subnet
      RDS Proxy
      Proxy Security Group
         │
         ▼
   DB Subnet
      Amazon RDS Database
      DB Security Group
```

---

## Security Design

The architecture implements **defense in depth** through multiple independent security layers:

| Layer | Mechanism | Scope |
|---|---|---|
| Network boundary | Internet Gateway + NAT Gateway | VPC-level ingress/egress control |
| Subnet isolation | Route Tables | Limits reachability between subnets |
| Instance-level | Security Groups (1, 2, Proxy, DB) | Stateful, per-resource firewall rules |
| Database access | RDS Proxy | Single, controlled access path to RDS |

> **Note:** Network ACLs (NACLs) are not configured in this setup, as Security Groups provide sufficient stateful traffic control for this architecture. NACLs can be added as an additional stateless layer if required by compliance policies.

---

## AWS Services Used

| Service | Role |
|---|---|
| **Amazon VPC** | Isolated virtual network |
| **Internet Gateway** | Public internet connectivity |
| **NAT Gateway** | Outbound internet for private subnets |
| **Amazon EC2** | Application compute layer |
| **Amazon RDS Proxy** | Database connection pooling & proxy |
| **Amazon RDS** | Managed relational database |
| **Security Groups** | Instance-level stateful firewall |
| **Route Tables** | Subnet traffic routing |

---

## Key Design Decisions

**Why RDS Proxy?**
RDS Proxy manages and pools database connections, reducing the load on RDS instances during traffic peaks. It also integrates with AWS IAM and Secrets Manager for enhanced credential management.

**Why separate the Proxy and DB into distinct subnets?**
Isolating the proxy and database into their own subnets allows granular security group rules to be applied independently. The database subnet has zero internet routing, making direct exposure impossible even through misconfiguration.

**Why NAT Gateway over a NAT instance?**
AWS-managed NAT Gateway is highly available within an Availability Zone, requires no maintenance, and scales automatically — making it more suitable for production workloads.

---

## Getting Started

### Prerequisites
- AWS Account with appropriate IAM permissions
- AWS CLI configured (`aws configure`)
- Terraform or AWS CloudFormation (optional, for IaC deployment)

### Deployment Steps

1. **Create the VPC** with a suitable CIDR block (e.g., `10.0.0.0/16`)
2. **Create four subnets** across the VPC with non-overlapping CIDR ranges:
   - Public Subnet: `10.0.1.0/24`
   - Private Subnet: `10.0.2.0/24`
   - Proxy Subnet: `10.0.3.0/24`
   - DB Subnet: `10.0.4.0/24`
3. **Attach an Internet Gateway** to the VPC
4. **Create a NAT Gateway** in the Public Subnet with an Elastic IP
5. **Configure Route Tables:**
   - Route Table 1 (Public): `0.0.0.0/0 → Internet Gateway`
   - Route Table 2 (Private): `0.0.0.0/0 → NAT Gateway`
6. **Create Security Groups** with least-privilege inbound rules
7. **Launch EC2 instances** in Public and Private subnets
8. **Provision RDS** in the DB Subnet
9. **Configure RDS Proxy** in the Proxy Subnet pointing to the RDS instance

---

## Repository Structure

```
.
├── README.md
├── architecture/
│   └── archi_diagram.jpeg
├── terraform/          # (if applicable)
│   ├── main.tf
│   ├── variables.tf
│   └── outputs.tf
└── docs/
    └── security-groups.md
```


*Built with a focus on security, scalability, and cloud best practices.*