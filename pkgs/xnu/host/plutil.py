#!/usr/bin/env python3
"""The two plutil(1) operations XNU's makefiles use, for hosts without it."""
import plistlib
import sys

arguments = [argument for argument in sys.argv[1:] if argument != "-s"]
output = None
if "-o" in arguments:
    index = arguments.index("-o")
    output = arguments[index + 1]
    del arguments[index:index + 2]

if arguments[:1] == ["-lint"] and len(arguments) == 2 and output is None:
    with open(arguments[1], "rb") as file:
        plistlib.load(file)
elif arguments[:2] == ["-convert", "binary1"] and len(arguments) == 3:
    with open(arguments[2], "rb") as file:
        value = plistlib.load(file)
    with open(output or arguments[2], "wb") as file:
        plistlib.dump(value, file, fmt=plistlib.FMT_BINARY)
else:
    sys.exit(f"plutil: unsupported arguments: {' '.join(sys.argv[1:])}")
