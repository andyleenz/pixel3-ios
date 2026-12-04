#!/bin/zsh
# launchd-daily.sh [OUT]: build the daily boot's launchd.plist (default work/test/launchd-tid.plist, read by
# tools/daily.sh): tools/iosroot-tweaks.py's DENY list applied to the IPSW's plist (tools/launchd-build.py), with
# wifid, both CommCenter jobs (the ADT picks one: cellular with bluecell=1) and keybagd kept, the Touch ID jobs
# (tools/fpc) and the sensor jobs (fastrpcd -v, sensd --daemon; tools/sensors/launchd-add.py) added.
set -eu
cd "${0:A:h}/.."
out=${1:-work/test/launchd-tid.plist}
python3 tools/launchd-build.py --job tools/fpc/com.apple.biometrickitd.mesa.plist \
	--job tools/fpc/com.blueline.sweetfpcd.plist "$out" com.apple.wifid com.apple.CommCenter com.apple.mobile.keybagd
python3 tools/sensors/launchd-add.py --sensd "$out" "$out" -v
