getent group sudo

read -p "Enter username: " user

read -p "Remove sudo access? (yes/no): " answer

if [ "$answer" = "yes" ]; then
    sudo deluser "$user" sudo
fi

getent group sudo

