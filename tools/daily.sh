#!/bin/zsh
# daily.sh [--flash] NAME [BOOTARG...]: the daily test boot (bluesh session, the iOS userland's tools, Touch ID, sensors,
# Metal and camera pieces pushed) with extra boot-args, then waits until bluesh answers and starts the live console
# (work/test/NAME-live.txt) and the link keepalive. bluecell=1: the cellular bridge, so CommCenter (the cellular job,
# in work/test/launchd-tid.plist with wifid; rebuild it with tools/launchd-daily.sh) runs instead of aborting every 15 s. bluesns=2 sweetmotion=0x77: sensors
# (SLPI, fastrpcd + sensd jobs in the same list) to iOS. End the session with `tools/bluesh.py done`.
# Logs: work/test/NAME.log (phonetest), work/test/NAME.txt (phonetest's own result, written at the end).
set -u
cd "${0:A:h}/.."
# --flash: the same boot flashed to boot_a for use without the Mac: no bluesh session (it reboots to recovery when
# it ends) and no live console; the phone stays in iOS across restarts (phonetest.sh --flash).
mode=(--run /usr/local/bin/bluesh --run-timeout 7200)
[ "${1:-}" = --flash ] && { mode=(--flash); shift; }
name=${1:?usage: tools/daily.sh [--flash] NAME [BOOTARG...]}; shift
pkill -f tools/usb-live.py
# On by default; giving KEY=VALUE yourself replaces that default (e.g. bluecell=0, bluesns=0).
cell=(); for d in bluecell=1 bluesns=2 sweetmotion=0x77; do case " $* " in *" ${d%%=*}="*) ;; *) cell+=("$d") ;; esac; done
caffeinate -i -t 7200 > /dev/null 2>&1 &
tools/phonetest.sh --name "$name" \
	--push work/test/inputs/bluemetal.procs:/usr/local/etc/bluemetal.procs \
	--push work/test/launchd-tid.plist:/System/Library/xpc/launchd.plist \
	--mkdir /System/Library/MediaCapture \
	--push tools/camera/bluecam/out/H13ISP.mediacapture:/System/Library/MediaCapture/H13ISP.mediacapture:755 \
	--push gpu/mesa-ios/out/bluevk.dylib:/usr/lib/bluevk.dylib \
	--push gpu/metal/out/bluemetal.dylib:/usr/lib/bluemetal.dylib \
	--push gpu/metal/out/BlueMetal.bundle/BlueMetal:/System/Library/Extensions/BlueMetal.bundle/BlueMetal:755 \
	--push tools/bluerun/out/openurl:/usr/local/bin/openurl \
	--push tools/bluerun/out/bluesh:/usr/local/bin/bluesh \
	--push tools/bluerun/out/bluels:/usr/local/bin/bluels \
	--push tools/bluerun/out/bluectl:/usr/local/bin/bluectl \
	--push work/camera/com.apple.jetsamproperties.D22.plist:/System/Library/LaunchDaemons/com.apple.jetsamproperties.D22.plist \
	--push work/camera/com.apple.jetsamproperties.D221.plist:/System/Library/LaunchDaemons/com.apple.jetsamproperties.D221.plist \
	--push work/camera/AVCaptureSession.D22.plist:/System/Library/PrivateFrameworks/CMCapture.framework/D22/AVCaptureSession.plist \
	--push work/camera/AVCaptureSession.D221.plist:/System/Library/PrivateFrameworks/CMCapture.framework/D221/AVCaptureSession.plist \
	--push gpu/eagl-ios/out/blueeagl.dylib:/usr/lib/blueeagl.dylib:755 \
	--push gpu/eagl-ios/out/blueeagl-gl.dylib:/usr/lib/blueeagl-gl.dylib:755 \
	--push work/test/inputs/com.apple.camera.plist:/var/mobile/Library/Preferences/com.apple.camera.plist:644 \
	--push work/test/inputs/com.apple.mobileslideshow.plist:/var/mobile/Library/Preferences/com.apple.mobileslideshow.plist:644 \
	--push tools/oslog/out/oslog:/usr/local/bin/oslog:755 \
	--push tools/camera/camtest/out/camtest:/usr/local/bin/camtest:755 \
	--push work/test/inputs/mg-tid.plist:/private/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist:644 \
	--push tools/bluerun/out/bluectl:/usr/local/bin/bluectl:755 \
	--push tools/camera/heicdec/out/heicdec:/usr/local/bin/heicdec:755 \
	--push tools/camera/bluevt/out/bluevt.dylib:/usr/lib/bluevt.dylib:755 \
	--push tools/bluerun/out/bluerm:/usr/local/bin/bluerm:755 \
	--push tools/bluerun/out/kbpass:/usr/local/bin/kbpass:755 \
	--push tools/camera/vtdec/out/vtdec:/usr/local/bin/vtdec:755 \
	--push tools/camera/vtenc/out/vtenc:/usr/local/bin/vtenc:755 \
	--push tools/bluerun/out/kmsg:/usr/local/bin/kmsg:755 \
	--push tools/bluerun/out/ktop:/usr/local/bin/ktop:755 \
	--push tools/bt/out/btup:/usr/local/bin/btup:755 \
	--push tools/bluerun/out/mgq:/usr/local/bin/mgq:755 \
	--push tools/bt/out/bluetool:/usr/local/bin/bluetool:755 \
	--mkdir /usr/local/share/bt \
	--push work/fw/bt/crbtfw21.tlv:/usr/local/share/bt/crbtfw21.tlv:644 \
	--push work/fw/bt/crnv21.bin:/usr/local/share/bt/crnv21.bin:644 \
	--push tools/daily-bluemetal.env:/usr/local/etc/bluemetal.env:644 \
	--push tools/qsee/out/qseeprobe:/usr/local/bin/qseeprobe:755 \
	--mkdir /usr/local/share/fpc \
	--push work/fw/fpc/cmnlib64.b00:/usr/local/share/fpc/cmnlib64.b00:644 \
	--push work/fw/fpc/cmnlib64.b01:/usr/local/share/fpc/cmnlib64.b01:644 \
	--push work/fw/fpc/cmnlib64.b02:/usr/local/share/fpc/cmnlib64.b02:644 \
	--push work/fw/fpc/cmnlib64.b03:/usr/local/share/fpc/cmnlib64.b03:644 \
	--push work/fw/fpc/cmnlib64.b04:/usr/local/share/fpc/cmnlib64.b04:644 \
	--push work/fw/fpc/cmnlib64.b05:/usr/local/share/fpc/cmnlib64.b05:644 \
	--push work/fw/fpc/cmnlib64.mdt:/usr/local/share/fpc/cmnlib64.mdt:644 \
	--push work/fw/fpc/fpctzappfingerprint.b00:/usr/local/share/fpc/fpctzappfingerprint.b00:644 \
	--push work/fw/fpc/fpctzappfingerprint.b01:/usr/local/share/fpc/fpctzappfingerprint.b01:644 \
	--push work/fw/fpc/fpctzappfingerprint.b02:/usr/local/share/fpc/fpctzappfingerprint.b02:644 \
	--push work/fw/fpc/fpctzappfingerprint.b03:/usr/local/share/fpc/fpctzappfingerprint.b03:644 \
	--push work/fw/fpc/fpctzappfingerprint.b04:/usr/local/share/fpc/fpctzappfingerprint.b04:644 \
	--push work/fw/fpc/fpctzappfingerprint.b05:/usr/local/share/fpc/fpctzappfingerprint.b05:644 \
	--push work/fw/fpc/fpctzappfingerprint.b06:/usr/local/share/fpc/fpctzappfingerprint.b06:644 \
	--push work/fw/fpc/fpctzappfingerprint.b07:/usr/local/share/fpc/fpctzappfingerprint.b07:644 \
	--push work/fw/fpc/fpctzappfingerprint.mdt:/usr/local/share/fpc/fpctzappfingerprint.mdt:644 \
	--mkdir /private/var/local:755 \
	--mkdir /private/var/local/tz:700 \
	--push work/test/inputs/gk-test.pw:/private/var/local/tz/gk-test.pw:600:0:0 \
	--mkdir /private/var/local/fpc:700 \
	--push work/test/inputs/gk-test.pw:/private/var/local/fpc/gk-test.pw:600:0:0 \
	--push work/bkdm/libBKDM1.rl.dylib:/usr/lib/libBKDM1.dylib:755 \
	--push tools/fpc/out/sweetfpcd:/usr/local/bin/sweetfpcd:755 \
	--push tools/fpc/out/fpcd_start:/usr/local/bin/fpcd_start:755 \
	--push tools/sensors/out/fastrpcd:/usr/local/bin/fastrpcd:755 \
	--push tools/sensors/out/sensd:/usr/local/bin/sensd:755 \
	--push tools/fpc/out/bgrun:/usr/local/bin/bgrun:755 \
	--mkdir /private/var/local/hexagon:755 \
	"${mode[@]}" \
	--grep 'BLUE SNS|SWEET MESA|SWEET AKS: Touch|sweetfpcd|fpcd|BKDM|biometrickitd|SWEET RPMB|BLUE PMEM|BLUE FPC|qseeprobe|BLUE BL|BLUE BT|BLUE BTBR|BLUE BTNUB|SWEET Sandbox|BLUE CAM: software|SWEET AKS: (load|save|create|system)|MKB_INIT|tears|Kernel doesn|BLUEVT|BLUE CAM: stream|BLUEGPU UAPI: pool|BLUE CAM: dev|rpool|rmtfs|SND|DRAM|panic|memsize|SWEET MOTION' \
	blueapps=1 sweetusb=2 bluepasscode=2 bluewifi=6 bluewifi_step=4 bluewifi_watch=0 "${cell[@]}" bluepmem=1 sweettouchid=1 "$@" > "work/test/$name.log" 2>&1 &
if [ "${mode[1]}" = --flash ]; then wait $!; tail -1 "work/test/$name.log"; exit; fi
until grep -q "] RAM boot" "work/test/$name.log" 2>/dev/null; do sleep 5; done
tools/bluesh.py wait 600 || exit 1
tools/usb-live.py "work/test/$name-live.txt" --secs 7100 --stamp > /dev/null 2>&1 &
tools/bluesh.py keepalive 1800 > /dev/null 2>&1 &
echo "daily.sh: $name up"
