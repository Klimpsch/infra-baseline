.PHONY: up harden verify down

up:
	cd terraform && terraform init -input=false && terraform apply -auto-approve
	sleep 30
	cd terraform && terraform apply -refresh-only -auto-approve
	cd terraform && terraform output -raw ansible_inventory > ../ansible/inventory/hosts.yml

harden: up
	cd ansible && ansible-playbook site.yml

verify:
	cd ansible && ansible-playbook verify.yml

down:
	cd terraform && terraform destroy -auto-approve
