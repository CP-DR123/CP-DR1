# type here which applications we want to remove
packages=("steam" "nmap" "wireshark")

for package in "${packages[@]}"; do
	# Check whether package is installed
	if dpkg-query -W -f='Status'"package" 2>/dev/null |
   	grep -q "install ok installed"; then
    		echo "Found: $package"

    	# this asks if this should be removed or not - double check
    	read -r -p "Remove $package? (yes/no): " answer
    	if [ "$answer" = "yes" ]; then
        	sudo apt remove "$package"
    	fi
	fi
done

