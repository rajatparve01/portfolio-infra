# Portfolio Webapp — AWS + Terraform + Jenkins CI/CD

## What this builds

- A **VPC** with 2 public subnets and 2 private subnets across 2 AZs
- **Jenkins** running on a single EC2 instance in a **public subnet** (this is your "public instance")
- Your **portfolio app** running on EC2 instances in **private subnets**, inside an **Auto Scaling Group** (min 2, max 4, scales on CPU) — these are your "private instances"
- An **Application Load Balancer** in the public subnets, terminating HTTPS and forwarding to the app instances
- **Route53 + ACM** for your domain name and free SSL certificate
- **NAT Gateway** so private instances can reach the internet (git, package installs) without being reachable from it
- Deploys happen via **AWS Systems Manager (SSM) Send-Command** — Jenkins never SSHes into the private instances (they don't even have a route to be SSHed into from outside)

```
GitHub push
    │  (webhook)
    ▼
Jenkins (public subnet, EC2)
    │  npm install/build
    │  aws ssm send-command → git pull + pm2 restart on every ASG instance
    ▼
App instances (private subnet, in Auto Scaling Group)
    │
    ▼
ALB (public subnets) ← Route53 (yourdomain.com) ← Internet
```

---

## Folder structure

```
portfolio-infra/
├── terraform/
│   ├── provider.tf
│   ├── variables.tf
│   ├── vpc.tf
│   ├── security-groups.tf
│   ├── iam.tf
│   ├── alb.tf
│   ├── asg-launch-template.tf
│   ├── jenkins-ec2.tf
│   ├── route53-acm.tf
│   ├── outputs.tf
│   ├── terraform.tfvars.example
│   └── user_data/
│       ├── app_user_data.sh       (installs Node, nginx, pm2, clones repo, runs it)
│       └── jenkins_user_data.sh   (installs Jenkins, Java, AWS CLI)
├── jenkins/
│   └── Jenkinsfile                (the CI/CD pipeline definition)
└── README.md
```

**Where things go:**
- `terraform/` → put this on your **local machine** (or a separate infra repo). You run `terraform apply` from here manually, once, to create everything.
- `jenkins/Jenkinsfile` → put this in the **root of your portfolio app's GitHub repo** (the same repo referenced by `github_repo_url`), not in this infra folder. Jenkins reads it from your app repo automatically.
- Your actual portfolio app code (React/Node/whatever) → its own GitHub repo, e.g. `github.com/you/portfolio-app`.

---

## Prerequisites

1. An AWS account with an IAM user that has admin (or at least EC2/VPC/IAM/ACM/Route53/ASG) permissions, and its access keys configured locally: `aws configure`
2. Terraform installed (`>= 1.5`): https://developer.hashicorp.com/terraform/install
3. An EC2 **key pair** already created in your target AWS region (EC2 Console → Key Pairs → Create), so you can SSH into Jenkins if needed
4. A domain name — either already in Route53, or registered elsewhere (GoDaddy, Namecheap, etc.)
5. Your portfolio app pushed to a GitHub repo, structured as a Node.js app with a `package.json` that has a `start` script (e.g. `"start": "node server.js"`). If it's a static site, adapt `app_user_data.sh` and the Jenkinsfile deploy step accordingly (serve via nginx directly instead of pm2).
6. Your own public IP address (for restricting SSH/Jenkins UI access): https://checkip.amazonaws.com

---

## Step 1 — Configure variables

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and fill in:
- `key_pair_name` — your existing EC2 key pair name
- `my_ip` — your IP in CIDR form, e.g. `49.36.123.45/32`
- `domain_name` — your domain, e.g. `yourdomain.com`
- `create_hosted_zone` — `true` if your domain is NOT already in Route53 (you'll update your registrar's nameservers afterward), `false` if it already is
- `github_repo_url` — HTTPS URL of your **app** repo
- `ami_id` in `variables.tf` — verify the Amazon Linux 2023 AMI ID for your chosen region (AMI IDs are region-specific); look it up via:
  ```bash
  aws ec2 describe-images --owners amazon \
    --filters "Name=name,Values=al2023-ami-*-x86_64" "Name=state,Values=available" \
    --query 'sort_by(Images, &CreationDate)[-1].ImageId' --region ap-south-1
  ```

## Step 2 — Deploy the infrastructure

```bash
terraform init
terraform plan      # review what will be created
terraform apply      # type "yes" to confirm
```

This takes ~5-10 minutes (mostly waiting on ACM DNS validation and the NAT Gateway).

When it finishes, note the outputs:
```bash
terraform output
```
You'll get `jenkins_url`, `alb_dns_name`, `app_url`, `autoscaling_group_name`, and (if applicable) `route53_nameservers`.

**If `create_hosted_zone = true`:** copy the `route53_nameservers` output values into your domain registrar's nameserver settings. DNS propagation can take up to 24-48 hours (usually much faster).

## Step 3 — Set up Jenkins

1. Open `jenkins_url` from the output (`http://<jenkins-ip>:8080`) — only reachable from `my_ip`.
2. Get the initial admin password:
   ```bash
   ssh -i /path/to/your-key.pem ec2-user@<jenkins_public_ip> \
     "sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
   ```
3. Install suggested plugins, then also install: **GitHub Integration Plugin**, **Pipeline**, **AWS Steps** (optional).
4. Create a new **Pipeline** job:
   - Definition: "Pipeline script from SCM"
   - SCM: Git → your app repo URL
   - Script Path: `Jenkinsfile` (must sit at the root of your app repo)
5. Under **Manage Jenkins → System**, nothing else is needed since AWS CLI on the Jenkins box uses its **IAM instance profile** (`jenkins_role` from Terraform) automatically — no access keys to manage.

## Step 4 — Connect the GitHub webhook

In your **app repo** on GitHub:
- Settings → Webhooks → Add webhook
- Payload URL: `http://<jenkins_public_ip>:8080/github-webhook/`
- Content type: `application/json`
- Trigger: "Just the push event"

Now every `git push` to `main` fires the webhook → Jenkins runs the pipeline → deploys to every instance in the Auto Scaling Group via SSM.

## Step 5 — Verify

- Visit `https://www.yourdomain.com` — should load your app through the ALB.
- Push a small change to your app repo and confirm Jenkins picks it up (Jenkins → your job → Build History) and the site updates within a minute or two.
- Check Auto Scaling: EC2 → Auto Scaling Groups → your ASG → Monitoring, to see it scale up under load and back down after.

---

## How the pieces fit together (summary)

| Requirement | How it's satisfied |
|---|---|
| Terraform-managed infra | All of `terraform/*.tf` |
| Code in private subnet | App instances launched into `aws_subnet.private[*]`, no public IP |
| One public + one private instance | Jenkins (public subnet) + app instances (private subnet, min 2 for HA) |
| Domain name | Route53 record aliasing to the ALB, ACM cert for HTTPS |
| Git repo | Your app lives in its own GitHub repo; Jenkinsfile lives in that repo too |
| Automatic deploy on push | GitHub webhook → Jenkins pipeline → `aws ssm send-command` to every ASG instance |
| Load balancing | `aws_lb.app` (ALB) with target group across both private subnets |
| Auto scaling | `aws_autoscaling_group.app` with a CPU-based target tracking policy |

## Cost note

Running this 24/7 includes: 1 NAT Gateway (~$32/mo + data), 1 ALB (~$16/mo + data), 2-4 t3.micro app instances, 1 t3.micro Jenkins instance, Route53 hosted zone ($0.50/mo). For a portfolio site, this is more than a static site needs (S3 + CloudFront would be near-free) — but it satisfies your requirement for a full VPC/ALB/ASG/Jenkins setup. Run `terraform destroy` when not actively demoing it, if cost is a concern.

## Cleanup

```bash
cd terraform
terraform destroy
```
