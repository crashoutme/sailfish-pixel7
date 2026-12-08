# Pixel 7: /dev/rfkill (connman's switch) must not cut the Bluetooth chip's power. Android's
# Bluetooth service owns that switch (it uses the sysfs file) and cannot recover otherwise.
import sys
p = sys.argv[1]
s = open(p).read()
a = s.index("static ssize_t rfkill_fop_write(")
head, tail = s[:a], s[a:]
old = "rfkill_set_block(rfkill, ev.soft);"
assert tail.count(old) == 2
tail = tail.replace(old, "rfkill_user_block(rfkill, ev.soft);")
helper = """/* The switch position is recorded (connman needs it) but the chip stays powered. */
static void rfkill_user_block(struct rfkill *rfkill, bool blocked)
{
	if (strcmp(rfkill->name, "nitrous_bluetooth")) {
		rfkill_set_block(rfkill, blocked);
		return;
	}
	rfkill_set_sw_state(rfkill, blocked);
	rfkill_event(rfkill);
}

"""
open(p, "w").write(head + helper + tail)
