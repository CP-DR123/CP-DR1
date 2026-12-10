sudo systemctl status ssh --no-pager

read -p "Disable SSH service? (yes/no): " answer

if [ "$answer" = "yes" ]; then
    sudo systemctl disable --now ssh
fi

