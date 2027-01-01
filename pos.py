import sys,time
n=sys.argv[1]
w=sys.stdout.write
if n=="full": w("\n".join("r%d"%i for i in range(100)))
if n=="top": w("\033[2J\033[3;1Hx")
if n=="alt": w("\033[?1049h\033[2J\033[1;1Htop\033[30;1Hbottom\033[3;4H")
if n=="altshort": w("\033[?1049h\033[2J\033[1;1Htop\033[10;1Hlast\033[3;4H")
if n=="altlow": w("\033[?1049h\033[2J\033[1;1Htop\033[30;1Hbottom")
if n=="first": w("\033[3J\033[2J\033[Honly")
sys.stdout.flush(); time.sleep(60)
