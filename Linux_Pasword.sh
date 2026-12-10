# this will install password quality checking
sudo apt update
sudo apt install -y libpam-pwquality

# this sets minimum password length
sudo sed -i '/^minlen[[:space:]]*=/d' /etc/security/pwquality.conf
echo "minlen = 12" | sudo tee -a /etc/security/pwquality.conf

# this sets expiry for 90 days
sudo sed -i 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS 90/' /etc/login.defs

# This shows current settings for password
grep '^minlen' /etc/security/pwquality.conf
grep '^PASS_MAX_DAYS' /etc/login.defs

