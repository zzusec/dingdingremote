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
changed=$SECONDS
while [ $((SECONDS - start)) -lt 3900 ]; do
    if [ -f shared/done.txt ]; then shot end; break; fi
    if [ "$(docker inspect -f '{{.State.Running}}' windows)" != true ]; then echo "the virtual machine stopped"; break; fi
    shot screen
    now="$(docker logs --tail 1 windows 2>&1 | tr -d '\r' | tail -c 160) | $(tail -n 1 shared/result.txt 2>/dev/null)"
    if [ "$now" != "$last" ]; then
        echo "$(((SECONDS - start) / 60)) min: $now" | tee -a results/progress.log
        last="$now"
        changed=$SECONDS
    elif [ -f shared/result.txt ] && [ $((SECONDS - changed)) -gt 900 ]; then
        echo "no progress for 15 minutes" | tee -a results/progress.log
        break
    fi
    sleep 30
done
docker logs windows 2>&1 | tr -d '\r' | tail -n 60 >results/machine.log
echo "took $(((SECONDS - start) / 60)) min"
[ -f shared/done.txt ]
