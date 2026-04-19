# Terraform + Ansible + S3 Project

## Overview
This project provisions AWS infrastructure using Terraform and configures it using Ansible.

## Features
- EC2 instance deployment
- S3 bucket integration
- IAM role for secure access
- Nginx web server setup
- Automated configuration with Ansible

## Workflow
1. Terraform creates infrastructure
2. EC2 gets IAM role
3. File uploaded to S3
4. Ansible installs dependencies and deploys app
5. Nginx serves the webpage

## Result
Access via EC2 Public IP

## Tech Stack
- AWS
- Terraform
- Ansible
- Linux
- Nginx
