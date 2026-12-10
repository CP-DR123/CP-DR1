# this will Install firewall
sudo apt update
sudo apt install -y ufw

# this will block unwanted incoming connections
sudo ufw default deny incoming

# this to allow outgoing connections
sudo ufw default allow outgoing

# this will ask if we need ssh or not
read -r -p "Allow SSH on port 22? (yes/no): " answer
if [ "$answer" = "yes" ]; then
	sudo ufw allow 22/tcp
fi

# this is to enable firewall
sudo ufw --force enable

# This shows firewall status
sudo ufw status verbose

