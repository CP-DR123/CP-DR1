grep -R "pam_faillock" /etc/pam.d/ 2>/dev/null

read -p "Open PAM configuration? (yes/no): " answer

if [ "$answer" = "yes" ]; then
    sudo pam-auth-update
fi


