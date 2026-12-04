#!/bin/zsh
# tools/soak.sh NAME [ROUNDS [MINUTES]]: on a running daily session, every MINUTES (10) for ROUNDS (10) rounds:
# free / wired / anonymous memory (16 KiB pages -> MiB), compressor, all-process CPU (one blueps sample),
# exec, crash and panic counts from the live log. Ends the session (tools/bluesh.py done) at the end.
cd "$(dirname "$0")/.."
name=${1:?name}; rounds=${2:-10}; mins=${3:-10}
L="work/test/$name-live.txt"
N=work/test
mib() { tools/bluesh.py run /usr/local/bin/bluectl sysctl "$1" 2>/dev/null | head -1 | awk '{print int($2*16/1024)}'; }
printf '%-6s %6s %6s %6s %6s %6s %6s %6s %6s\n' min free wired anon cmprMB cpu% execs crashes panics
for r in $(seq 0 "$rounds"); do
	free=$(mib vm.page_free_count); wired=$(mib vm.page_wire_count); anon=$(mib vm.page_pageable_internal_count)
	cmp=$(tools/bluesh.py run /usr/local/bin/bluectl sysctl vm.compressor_compressed_bytes 2>/dev/null | head -1 | awk '{print int($2/1048576)}')
	tools/bluesh.py run /usr/local/bin/blueps > "$N/$name-ps$r.txt" 2>&1
	cpu=$(grep -o 'together [0-9.]*' "$N/$name-ps$r.txt" | awk '{print $2}')
	ex=$(grep -a -c '^exec ' "$L"); cr=$(grep -a -c '^CRASH [A-Za-z].*\[' "$L"); pa=$(grep -a -c -i 'panic' "$L")
	printf '%-6s %6s %6s %6s %6s %6s %6s %6s %6s\n' $((r * mins)) "$free" "$wired" "$anon" "$cmp" "$cpu" "$ex" "$cr" "$pa"
	[ "$r" -lt "$rounds" ] && sleep $((mins * 60))
done
echo "crashes by process:"; grep -a -o '^CRASH [A-Za-z.]*\[' "$L" | sort | uniq -c | sort -rn | head
echo "execs by process:"; grep -a '^exec ' "$L" | sort | uniq -c | sort -rn | head -8
tools/bluesh.py done > /dev/null 2>&1
