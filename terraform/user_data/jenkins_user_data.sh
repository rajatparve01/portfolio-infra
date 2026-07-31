#!/bin/bash
# Runs once when the Jenkins EC2 instance (public subnet) first boots.
set -e
exec > /var/log/user-data.log 2>&1

dnf update -y
dnf install -y java-17-amazon-corretto git

# Jenkins repo + install
curl -fsSL https://pkg.jenkins.io/redhat-stable/jenkins.repo -o /etc/yum.repos.d/jenkins.repo
rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
dnf install -y jenkins

# AWS CLI v2 (needed for aws ssm send-command from the Jenkinsfile)
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
dnf install -y unzip
unzip -q awscliv2.zip
./aws/install

systemctl enable jenkins
systemctl start jenkins
