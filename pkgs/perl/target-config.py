"""Print a perl config.sh: the recorded answer files, merged, with overrides.

Usage: target-config.py <answers>... <key>=<value>...
"""
import re
import sys

answers = {}
overrides = {}
for argument in sys.argv[1:]:
    key, equals, value = argument.partition("=")
    if equals:
        overrides[key] = value
        continue
    with open(argument) as file:
        for line in file:
            if line.startswith("#"):
                continue
            match = re.fullmatch(r"(\w+)='([^']*)'\n", line)
            if not match:
                sys.exit(f"{argument}: not an answer: {line!r}")
            if match[1] in answers:
                sys.exit(f"{argument}: {match[1]} is answered twice")
            answers[match[1]] = match[2]

for key, value in overrides.items():
    if key not in answers:
        sys.exit(f"no recorded answer for {key}")
    if "'" in value:
        sys.exit(f"{key}: cannot quote {value!r}")
    answers[key] = value

print("#!/bin/sh")
for key in sorted(answers):
    print(f"{key}='{answers[key]}'")
