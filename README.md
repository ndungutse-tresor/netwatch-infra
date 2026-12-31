# NetWatch Cloud Deploy (Terraform + AWS)

Infrastructure as code for running the [NetWatch API](https://github.com/ndungutse-tresor/netwatch-api) on one small AWS server, plus a pipeline that deploys a new version with one click.

```
terraform apply ──► AWS: firewall (security group) + SSH key + Ubuntu VM ──► first boot installs Docker, runs ghcr.io image
GitHub "Run workflow" ──► SSH to the VM ──► docker pull new tag ──► restart ──► check /health
```

## What gets created

| Resource | Why |
|---|---|
| `aws_security_group` | Firewall: port 80 open to everyone, port 22 (SSH) open only to **your** IP |
| `aws_key_pair` | Your SSH public key, so only you can log in (no passwords) |
| `aws_instance` | One Ubuntu 24.04 `t3.micro` VM, encrypted 8 GB disk, IMDSv2 required |
| `user-data.sh.tftpl` | First-boot script: installs Docker, starts the container on port 80 |

Everything is tagged `Project = netwatch`, and `terraform destroy` removes all of it.

## Before you start (costs and safety)

- You need your own AWS account. AWS asks for a payment card at sign-up. New accounts get free-tier credits, and `t3.micro` is free-tier eligible in most regions, but **check the free tier page in your own account before creating anything**.
- In the AWS console, create a **budget alert** (Billing > Budgets, for example USD 1) on day one.
- Don't use the root account for daily work: create an IAM user for yourself, and never commit access keys. They live only in `~/.aws/credentials`.
- Run `terraform destroy` when you finish practising.

## Steps

```bash
# 1. Tools: install Terraform and the AWS CLI (see their official install pages), then:
aws configure                      # paste your IAM user's access key; region eu-west-1
ssh-keygen -t ed25519 -f ~/.ssh/netwatch -N ""

# 2. Settings
cd terraform
cp terraform.tfvars.example terraform.tfvars
curl -s https://checkip.amazonaws.com          # your public IP, put it in my_ip_cidr with /32

# 3. Make sure the image exists: the netwatch-api pipeline publishes
#    ghcr.io/<you>/netwatch-api:latest, then set that package to Public in GitHub
#    (Packages > netwatch-api > Package settings), or the server can't pull it.

# 4. Create the server
terraform init
terraform plan        # read it: it should say "3 to add"
terraform apply       # type yes
terraform output url  # open it after 2-3 minutes

# 5. Look around on the server
ssh -i ~/.ssh/netwatch ubuntu@$(terraform output -raw public_ip)
docker ps
sudo tail -n 30 /var/log/cloud-init-output.log

# 6. Clean up
terraform destroy
```

## One-click deploys (`.github/workflows/deploy.yml`)

Add two repository secrets: `SERVER_IP` (from `terraform output public_ip`) and `SSH_PRIVATE_KEY` (the contents of `~/.ssh/netwatch`). Then in the Actions tab choose **Deploy > Run workflow**, enter a tag (a commit such as `3f2a1bc`, or `latest`), and the pipeline will SSH in, pull that image, restart the container and check `/health`.

To roll back, run it again with the previous commit's tag.

Note: SSH is open only to your IP, so GitHub's runners can't reach port 22 until you allow them. For practice, the simplest way is to widen `my_ip_cidr` briefly while you deploy and set it back afterwards. A safer setup uses AWS Systems Manager instead of SSH; that's a good next step.

`terraform-check.yml` runs `terraform fmt` and `terraform validate` on every push. It has no AWS credentials, so it can never change your account.

## What I learned (talking points)

- Infrastructure as code: the server is described in files, reviewed like code and rebuilt the same way every time.
- The Terraform workflow: `init`, `plan` (what will change), `apply`, `destroy`, and why state files must never go into git.
- Cloud networking basics: security groups as firewalls, least access (SSH from one IP), public IP and DNS.
- Server hardening basics: key-only SSH, encrypted disk, IMDSv2.
- Bootstrapping with cloud-init user data.
- Continuous deployment with a manual trigger, health checks after deploy, and rollback by image tag.
- Cost control: budgets, free tier limits, tagging and tearing down.
