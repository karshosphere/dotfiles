#!/usr/bin/env bash

clear

# information to display
STORAGE=$(df -h 2>/dev/null | grep "C:" | head -n 1 | awk '{print $3"/"$2" ("$5")"}')
MEMORY=$(free -m | awk '/^Mem:/ { printf "%sM/%sM (%d%%)\n", $3, $2, int(($3/$2)*100 + 0.5) }')
PACKAGES=$(dpkg -l | wc -l)

# Uptime
read -r SECONDS_UP _ < /proc/uptime
SECONDS_UP=${SECONDS_UP%.*}
DAYS=$(( SECONDS_UP / 86400 ))
HOURS=$(( SECONDS_UP % 86400 / 3600 ))
MINS=$(( SECONDS_UP % 3600 / 60 ))
if (( DAYS > 0 )); then
    UPTIME=$(printf '%dd %d:%02d' "$DAYS" "$HOURS" "$MINS")
elif (( HOURS > 0 )); then
    UPTIME=$(printf '%d:%02d' "$HOURS" "$MINS")
else
    UPTIME="$MINS mins"
fi

echo ""
echo -e "\e[37m░░╚══╗░╔═╔════╝  \e[31m $(uname -r)"
echo -e "\e[37m╚═╦═╗╠═╩═╩╗╔═╦═╗ \e[32m Uptime......: \e[1;32m$UPTIME"
echo -e "\e[37m░░║▒╠╣▒▒▒▒╠╣▒║▒║ \e[33m Packages....: \e[1;33m$PACKAGES"
echo -e "\e[37m╔═╩═╝╠═╦═╦╝╚═╩═╝ \e[34m Disk........: \e[1;34m$STORAGE"
echo -e "\e[37m░░╔══╝░╚═╚════╗  \e[35m Memory......: \e[1;35m$MEMORY"
