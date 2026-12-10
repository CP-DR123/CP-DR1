awk -F: '$3 >= 1000 && $3 < 65534 {print $1}' /etc/passwd
#these are the max amount of users there can be
read -p "Enter username: " user
if ! id "$user" &>/dev/null; then
	echo "User not found"
	exit
fi
if [ "(id-u"user")" -lt 1000 ] || [ "user"="SUDO_USER" ] || [ "user"="(whoami)" ]; then
# sudo user is root so superuser and whoami is we ourself
	echo "Cannot modify this user"
	exit
fi
echo "1. Retain user"
echo "2. Disable user"
echo "3. Remove user"
read -p "Enter choice: " choice
case $choice in
	1) echo "User retained" ;;
	2) sudo usermod -L "$user" ;;
	3)
    	read -p "Confirm removal (yes/no): " confirm
    	if [ "$confirm" = "yes" ]; then
        	sudo userdel "$user"
        	echo "User removed"
    	fi
    	;;
	*) echo "Invalid choice" ;;
esac

