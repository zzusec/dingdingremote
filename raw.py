import os, sys, tty, time
tty.setraw(0)
os.write(1, b"RAW " + sys.argv[1].encode() + b"\r\n")
with open(sys.argv[1], "ab", 0) as f:
    while True:
        data = os.read(0, 1024)
        if not data: break
        f.write(("%.3f %r\n" % (time.time() % 1000, data)).encode())
        os.write(1, b"got " + repr(data).encode() + b"\r\n")
