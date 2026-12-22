# aws-banking-ec2-infra

Infrastructure for a **single-server (monolith) lab**: one private EC2 server in its own VPC, reached only through AWS Systems Manager Session Manager. Nothing is installed on the server, so you can set up the database, the app and the monitoring yourself.

Built with Terraform from the module library [bkrrajmali/aws-terraform-modules](https://github.com/bkrrajmali/aws-terraform-modules) at tag `v1.3.0`. Every setting is in `terraform/terraform.tfvars`.

```mermaid
flowchart LR
  PC["Your PC<br/>Git Bash + AWS CLI"] -- "Session Manager<br/>(shell or port tunnel)" --> SSM["AWS Systems Manager"]
  subgraph VPC["VPC 10.60.0.0/16"]
    subgraph PUB["Public subnets"]
      NAT["NAT gateway"]
    end
    subgraph PRIV["Private subnets"]
      EC2["EC2 banking-ec2-server<br/>Amazon Linux 2023, t3.small<br/>no public IP, no SSH, no inbound rules"]
    end
    EC2 -- "outbound only" --> NAT
  end
  SSM --> EC2
  NAT --> IGW["Internet gateway"] --> NET["Internet<br/>(packages, AWS APIs)"]
```

## What gets created

| Part | Details |
|---|---|
| VPC | `10.60.0.0/16`, 2 public + 2 private subnets in 2 availability zones |
| Internet access | internet gateway for the public subnets; 1 NAT gateway so the private server can reach the internet (outbound only) |
| EC2 server | `banking-ec2-server`: Amazon Linux 2023, t3.small, 20 GB disk, in a private subnet, no public IP, IMDSv2 only |
| Access | **no SSH key and no inbound rules**: you log in with Session Manager |
| IAM role | `banking-ec2-ec2` with `AmazonSSMManagedInstanceCore`; optionally `CloudWatchAgentServerPolicy` (see below) |

The VPC uses `10.60.0.0/16`, so this lab can run beside `aws-banking-infra` (`10.50.0.0/16`) in the same account.

**Cost:** about **US$1.75 a day** while it runs in us-east-1 (NAT gateway about $1.08, server about $0.50, NAT's public IP about $0.12, disk about $0.05), plus data transfer. Check the [EC2 pricing page](https://aws.amazon.com/ec2/pricing/on-demand/) for current prices. **Destroy it when you're done.**

## Before you start

On your PC (Git Bash on Windows works):

- [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html), signed in (`aws configure`)
- [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) for the AWS CLI
- [Terraform](https://developer.hashicorp.com/terraform/install) 1.6 or newer (OpenTofu works too)
- `jq`, `git`

## Deploy

```bash
git clone https://github.com/bkrrajmali/aws-banking-ec2-infra.git
cd aws-banking-ec2-infra
```

Set your name in the Owner tag. Use your own file, so your changes are never committed (`*.auto.tfvars` is git-ignored):

```bash
cat > terraform/my.auto.tfvars <<'EOF'
tags = { Owner = "your-name" }
EOF
```

Then check, deploy and verify:

```bash
scripts/00-check-prereqs.sh   # tools, AWS access, settings
scripts/01-deploy.sh          # review the plan, type yes (about 5 minutes)
scripts/02-verify.sh          # every line should be PASS
```

`02-verify.sh` checks that the server is running, has no public IP, no SSH key and no inbound rules, requires IMDSv2, and is **Online** in Session Manager. If Session Manager isn't online yet, wait 3 to 5 minutes and run it again.

The same commands as `make check`, `make deploy`, `make verify`, `make connect`, `make tunnel` and `make destroy`.

## Connect

```bash
scripts/03-connect.sh           # print the details
scripts/03-connect.sh ec2       # shell on the server; then: sudo -i
scripts/03-connect.sh tunnel    # port 8080 on the server -> http://localhost:8090 on your PC
```

Use another pair of ports with `scripts/03-connect.sh tunnel <server-port> <pc-port>`. Leave the tunnel window open while you use the app.

You can also connect from the console: **EC2 → Instances →** tick **banking-ec2-server → Connect → Session Manager → Connect**.

## What to do next on the server

The server is empty on purpose. A typical lab:

1. Install PostgreSQL 16: `dnf install -y postgresql16-server postgresql16`, then `postgresql-setup --initdb` and `systemctl enable --now postgresql`.
2. Create a database, a user and a table, then run a small web app on port 8080 as a systemd service.
3. Open it on your PC with `scripts/03-connect.sh tunnel` at http://localhost:8090.
4. Add CloudWatch monitoring: the agent (metrics and logs), metric filters, an SNS topic, alarms and a dashboard.

### CloudWatch Agent permission

The CloudWatch Agent needs `CloudWatchAgentServerPolicy` on the server's role. Choose one way:

- **Terraform:** set `cloudwatch_agent = true` in the `ec2` block of `terraform.tfvars` and run `scripts/01-deploy.sh` again.
- **By hand (to practise IAM):** IAM → Roles → `banking-ec2-ec2` → Add permissions → Attach policies → `CloudWatchAgentServerPolicy`. **Detach it again before destroying**: a policy Terraform didn't attach blocks deleting the role. `99-destroy.sh` warns you and prints the command.

## Settings

All in `terraform/terraform.tfvars`; anything you leave out uses the default in `terraform/variables.tf`.

| Setting | Default | Meaning |
|---|---|---|
| `region` | `us-east-1` | AWS region |
| `project` | `banking-ec2` | name prefix for every resource |
| `network.vpc_cidr` | `10.60.0.0/16` | VPC address range |
| `network.az_count` | `2` | number of availability zones (one public + one private subnet each) |
| `ec2.instance_type` | `t3.small` | server size (2 vCPU, 2 GB) |
| `ec2.volume_size` | `20` | disk in GB |
| `ec2.cloudwatch_agent` | `false` | also attach `CloudWatchAgentServerPolicy` |

## Destroy

```bash
scripts/99-destroy.sh
```

This deletes the VPC, NAT gateway and server, **including everything you installed on it**. Delete what you created by hand first: CloudWatch alarms, dashboards, log groups, metric filters and SNS topics. Terraform doesn't know about them, and they keep costing money.

## Repository layout

```
terraform/   versions.tf  variables.tf  terraform.tfvars  network.tf  ec2.tf  outputs.tf
scripts/     lib.sh  00-check-prereqs.sh  01-deploy.sh  02-verify.sh  03-connect.sh  99-destroy.sh
```
