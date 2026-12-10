keep="ssh"
newpass='6767Rizz@Skibidi:)'

if [ "$(id -u)" != 0 ]; then
  echo "run with sudo"
  exit 1
fi

me=${SUDO_USER:-root}
echo "type the names from the readme, separated by spaces"
read -rp "authorized admins: " admins
read -rp "authorized users: " users
admins=$(printf '%s\n' "$admins" | tr ',' ' ' | tr 'A-Z' 'a-z' | tr -cd 'A-Za-z0-9_. -')
users=$(printf '%s\n' "$users" | tr ',' ' ' | tr 'A-Z' 'a-z' | tr -cd 'A-Za-z0-9_. -')
if [ -z "${admins// /}${users// /}" ]; then
  echo "no names entered, stopping so nothing gets deleted"
  exit 1
fi
export DEBIAN_FRONTEND=noninteractive
bk=/root/backup_$(date +%H%M%S)
mkdir -p "$bk"
cp -a /etc/passwd /etc/shadow /etc/group /etc/gshadow /etc/sudoers /etc/sudoers.d /etc/ssh /etc/pam.d /etc/login.defs /etc/security "$bk" 2>/dev/null
dpkg --get-selections > "$bk/packages.txt"
echo "backup saved in $bk"
echo "running as $me, this account wont be touched"

inlist() {
  for x in $2; do
    [ "$x" = "$1" ] && return 0
  done
  return 1
}
apt-get update
apt-get install -y libpam-pwquality cracklib-runtime ufw auditd unattended-upgrades
echo "--- users"
for u in $(getent passwd | awk -F: '$3>=1000 && $3<65534 {print $1}'); do
  [ "$u" = "$me" ] && continue
  if ! inlist "$u" "$admins $users"; then
    echo "deleting $u (not in readme)"
    pkill -KILL -u "$u" 2>/dev/null
    userdel -f "$u"
  fi
done
for u in $(awk -F: '$3==0 && $1!="root" {print $1}' /etc/passwd); do
  echo "uid 0 account $u, deleting"
  userdel -f "$u"
done
for u in $admins; do
  if getent passwd "$u" >/dev/null; then
    usermod -aG sudo "$u"
  else
    echo "WARNING: $u is in the readme but doesnt exist"
  fi
done
for u in $(getent passwd | awk -F: '$3>=1000 && $3<65534 {print $1}'); do
  [ "$u" = "$me" ] && continue
  inlist "$u" "$admins" && continue
  gpasswd -d "$u" sudo 2>/dev/null
  gpasswd -d "$u" admin 2>/dev/null
done
if getent group nopasswdlogin >/dev/null; then
  for u in $(getent group nopasswdlogin | cut -d: -f4 | tr ',' ' '); do
    gpasswd -d "$u" nopasswdlogin
  done
fi
echo "--- passwords"
hash=$(openssl passwd -6 "$newpass")
for u in $(getent passwd | awk -F: '$3>=1000 && $3<65534 {print $1}'); do
  [ "$u" = "$me" ] && continue
  echo "$u:$hash" | chpasswd -e
  chage -M 30 -m 7 -W 7 "$u"
done
chage -m 7 -W 7 "$me"
sed -i 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS   30/; s/^PASS_MIN_DAYS.*/PASS_MIN_DAYS   7/; s/^PASS_WARN_AGE.*/PASS_WARN_AGE   7/; s/^UMASK.*/UMASK           027/' /etc/login.defs
cat > /etc/security/pwquality.conf <<EOF
minlen = 10
ucredit = -1
lcredit = -1
dcredit = -1
ocredit = -1
difok = 3
maxrepeat = 3
usercheck = 1
enforce_for_root
EOF
cat > /usr/share/pam-configs/faillock <<EOF
Name: faillock
Default: no
Priority: 0
Auth-Type: Primary
Auth:
	[default=die] pam_faillock.so authfail
Account-Type: Additional
Account:
	required pam_faillock.so
EOF
cat > /usr/share/pam-configs/faillock_notify <<EOF
Name: faillock notify
Default: no
Priority: 1024
Auth-Type: Primary
Auth:
	requisite pam_faillock.so preauth
EOF
sed -i 's/^# *deny.*/deny = 3/; s/^# *unlock_time.*/unlock_time = 900/' /etc/security/faillock.conf
grep -q '^deny' /etc/security/faillock.conf || echo "deny = 3" >> /etc/security/faillock.conf
pam-auth-update --force --enable pwquality faillock faillock_notify
sed -i 's/ nullok//' /etc/pam.d/common-auth /etc/pam.d/common-password
grep -q 'remember=' /etc/pam.d/common-password || sed -i '/pam_unix.so/ s/$/ remember=5/' /etc/pam.d/common-password
echo "--- ssh"
cp /etc/ssh/sshd_config /root/sshd_config.bak
for f in /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf; do
  [ -f "$f" ] || continue
  sed -i -E 's/^[[:space:]]*(PermitRootLogin|PermitEmptyPasswords|X11Forwarding|MaxAuthTries|IgnoreRhosts|HostbasedAuthentication|ClientAliveInterval|ClientAliveCountMax|LoginGraceTime)[[:space:]=].*/#&/' "$f"
done
mkdir -p /etc/ssh/sshd_config.d /run/sshd
cat > /etc/ssh/sshd_config.d/00-hardening.conf <<EOF
PermitRootLogin no
PermitEmptyPasswords no
X11Forwarding no
MaxAuthTries 4
IgnoreRhosts yes
HostbasedAuthentication no
ClientAliveInterval 300
ClientAliveCountMax 2
LoginGraceTime 60
EOF
grep -q '^Include' /etc/ssh/sshd_config && sed -i '/^Include/d' /etc/ssh/sshd_config
sed -i '1i Include /etc/ssh/sshd_config.d/*.conf' /etc/ssh/sshd_config
if sshd -t; then
  systemctl restart ssh || systemctl restart sshd
else
  echo "sshd config broke, putting the old one back"
  cp /root/sshd_config.bak /etc/ssh/sshd_config
fi
[ "$me" != root ] && id -nG "$me" | grep -qw sudo && passwd -l root
echo "--- firewall"
for p in $(sshd -T | awk '/^port /{print $2}'); do
  ufw allow "$p"/tcp
done
for s in $keep; do
  case "$s" in
    apache2|nginx|web|http) ufw allow 80/tcp; ufw allow 443/tcp ;;
    vsftpd|ftp|proftpd) ufw allow 21/tcp ;;
    samba|smb) ufw allow 445/tcp; ufw allow 139/tcp ;;
  esac
done
ufw default deny incoming
ufw default allow outgoing
ufw --force enable
for f in /etc/lightdm/lightdm.conf /etc/lightdm/lightdm.conf.d/*.conf; do
  [ -f "$f" ] && sed -i 's/^allow-guest=.*/allow-guest=false/' "$f"
done
if [ -d /etc/lightdm ]; then
  mkdir -p /etc/lightdm/lightdm.conf.d
  printf '[Seat:*]\nallow-guest=false\n' > /etc/lightdm/lightdm.conf.d/99-noguest.conf
fi
cat > /etc/sysctl.d/99-hardening.conf <<EOF
net.ipv4.tcp_syncookies = 1
net.ipv4.ip_forward = 0
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.all.log_martians = 1
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv6.conf.all.accept_redirects = 0
kernel.randomize_va_space = 2
kernel.dmesg_restrict = 1
fs.suid_dumpable = 0
EOF
sysctl --system >/dev/null
chmod 644 /etc/passwd /etc/group
chmod 640 /etc/shadow /etc/gshadow
chown root:shadow /etc/shadow /etc/gshadow
chmod 600 /etc/ssh/sshd_config
chmod 440 /etc/sudoers
chmod 600 /etc/crontab
cp -a /etc/sudoers /root/sudoers.bak
cp -a /etc/sudoers.d /root/sudoers.d.bak
for f in /etc/sudoers /etc/sudoers.d/*; do
  [ -f "$f" ] && sed -i 's/NOPASSWD: *//; s/^Defaults.*!authenticate/#&/' "$f"
done
if ! visudo -c >/dev/null; then
  cp -a /root/sudoers.bak /etc/sudoers
  cp -a /root/sudoers.d.bak/. /etc/sudoers.d/
fi
systemctl enable --now auditd apparmor
echo 'APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";' > /etc/apt/apt.conf.d/20auto-upgrades
echo "--- removing bad programs"
bad="john john-data hydra hydra-gtk nmap zenmap ncat ophcrack ophcrack-cli wireshark tshark aircrack-ng kismet nikto sqlmap medusa hashcat fcrackzip crunch dsniff ettercap-text-only ettercap-graphical wifite reaver bettercap metasploit-framework masscan hping3 netdiscover yersinia telnetd inetutils-telnetd rsh-server talk deluge transmission-gtk transmission-cli qbittorrent rtorrent amule frostwire vuze ktorrent netcat-traditional socat freeciv aisleriot gnome-mahjongg gnome-mines gnome-sudoku"
gone=""
for p in $bad; do
  inlist "$p" "$keep" && continue
  dpkg -s "$p" >/dev/null 2>&1 && gone="$gone $p"
done
[ -n "$gone" ] && apt-get purge -y $gone
for s in vsftpd proftpd apache2 nginx smbd nmbd snmpd avahi-daemon cups isc-dhcp-server bind9 slapd nfs-server rpcbind; do
  inlist "$s" "$keep" && continue
  if systemctl list-unit-files | grep -q "^$s.service"; then
    echo "stopping $s"
    systemctl disable --now "$s"
  fi
done
apt-get autoremove -y
echo "--- updating"
apt-get -y -o Dpkg::Options::=--force-confold full-upgrade
echo
echo "--- media files (not deleted, check them and rm what shouldnt be there)"
find /home /srv /opt /var/www /tmp -type f \( -iname '*.mp3' -o -iname '*.mp4' -o -iname '*.avi' -o -iname '*.mkv' -o -iname '*.wav' -o -iname '*.flac' -o -iname '*.ogg' -o -iname '*.mov' -o -iname '*.wmv' \) 2>/dev/null | tee /root/media_found.txt
echo
echo "--- world writable files"
find / -xdev -type f -perm -0002 -not -path '/proc/*' -not -path '/sys/*' 2>/dev/null | head -30
echo
echo "--- suid files (look for bash find vim python cp etc)"
find / -xdev -perm -4000 -type f 2>/dev/null
echo
echo "--- listening ports"
ss -tulnp
echo
echo "--- cron jobs"
for u in $(cut -d: -f1 /etc/passwd); do
  crontab -l -u "$u" 2>/dev/null | grep -vE '^(#|$)' | sed "s/^/$u: /"
done
echo
echo "still todo by hand: forensics questions, sudo -l for odd rules in /etc/sudoers.d, browser settings, check scoring report"
