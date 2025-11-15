#!/bin/bash
terraform apply --auto-approve
sleep 60
ansible-playbook site.yml