#!/bin/bash
# Follows the virtual machine until the test inside it is done.
set -u
mkdir -p results
shot() {
    docker exec windows bash -c 'rm -f /tmp/s.ppm; exec 3<>/dev/tcp/localhost/7100; printf "screendump /tmp/s.ppm\r\n" >&3; sleep 2; cat /tmp/s.ppm' >/tmp/s.ppm 2>/dev/null
    [ -s /tmp/s.ppm ] && python3 -c 'import sys; from PIL import Image; Image.open(sys.argv[1]).save(sys.argv[2], quality=70)' /tmp/s.ppm "results/$1.jpg"
}
python3 -c 'import PIL' 2>/dev/null || pip install -q --break-system-packages pillow
start=$SECONDS
last=""
cut=""
changed=$SECONDS
while [ $((SECONDS - start)) -lt 3900 ]; do
    if [ -f shared/done.txt ]; then shot end; break; fi
    if [ "$(docker inspect -f '{{.State.Running}}' windows)" != true ]; then echo "the virtual machine stopped"; break; fi
    if [ -z "$cut" ] && [ -f shared/result.txt ]; then
        # Windows is installed, nothing more has to be downloaded. The shared folder is inside the container.
        address="$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' windows)"
        sudo iptables -I DOCKER-USER -s "$address" -j REJECT && cut=1
        echo "offline: $address" | tee -a results/progress.log
    fi
    shot screen
    minute=$(((SECONDS - start) / 60))
    if [ -f shared/result.txt ] && [ $((minute % 2)) = 0 ]; then cp results/screen.jpg "results/at-$minute-min.jpg" 2>/dev/null; fi
    now="$(docker logs --tail 1 windows 2>&1 | tr -d '\r' | tail -c 160) | $(tail -n 1 shared/result.txt 2>/dev/null) | $(tail -n 1 shared/steps.txt 2>/dev/null | tr -d '\r')"
    if [ "$now" != "$last" ]; then
        echo "$(((SECONDS - start) / 60)) min: $now" | tee -a results/progress.log
        last="$now"
        changed=$SECONDS
    elif [ -f shared/result.txt ] && [ $((SECONDS - changed)) -gt 600 ]; then
        echo "no progress for 10 minutes" | tee -a results/progress.log
        break
    fi
    sleep 10
done
docker logs windows 2>&1 | tr -d '\r' | tail -n 60 >results/machine.log
echo "took $(((SECONDS - start) / 60)) min"
if [ ! -f shared/done.txt ]; then
    # What the test wrote on the disk of the virtual machine.
    docker stop -t 20 windows >/dev/null
    disk="$(sudo find storage -name 'data.*' -size +1G | head -n 1)"
    loop="$(sudo losetup -rPf --show "$disk")"
    mkdir -p disk results/oem
    for part in "$loop"p*; do
        sudo mount -t ntfs3 -o ro,force "$part" disk 2>/dev/null || sudo mount -t ntfs-3g -o ro "$part" disk 2>/dev/null || continue
        sudo find disk/OEM -maxdepth 1 \( -name '*.txt' -o -name '*.log' \) -exec cp {} results/oem/ \; 2>/dev/null
        sudo umount disk
    done
    sudo chown -R "$(id -u)" results
    ls -l results/oem
    exit 1
fi
