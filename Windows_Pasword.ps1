# minimum password length is 12
net accounts /minpwlen:12
# the password will expire after 90 days
net accounts /maxpwage:90
# the password will not be the past 5 ones
net accounts /uniquepw:5
# this will show the current policies for password
net accounts

