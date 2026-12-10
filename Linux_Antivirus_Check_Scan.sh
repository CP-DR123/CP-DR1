sudo apt install -y clamav

read -p "Scan home folders? (yes/no): " answer

if [ "$answer" = "yes" ]; then
    sudo clamscan -r -i /home
fi

