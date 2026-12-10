sudo systemctl status auditd --no-pager

read -p "Install and enable auditing? (yes/no): " answer

if [ "$answer" = "yes" ]; then
    sudo apt install -y auditd
    sudo systemctl enable --now auditd
fi

sudo systemctl status auditd --no-pager

