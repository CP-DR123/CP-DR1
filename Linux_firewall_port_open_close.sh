read -p "Enter port number: " port

echo "1. Open Port"
echo "2. Close Port"

read -p "Enter choice: " choice

if [ "$choice" = "1" ]; then
    sudo ufw allow "$port/tcp"
    echo "Port $port opened"

elif [ "$choice" = "2" ]; then
    sudo ufw delete allow "$port/tcp"
    echo "Port $port rule removed"
fi

sudo ufw status

