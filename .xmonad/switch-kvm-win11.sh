#!/usr/bin/env bash

NODE=pve
VM_LINUX=100
VM_WIN11=105
# the API token stays out of git: ~/.config/pve/kvm.env sets PVE_TOKEN
. ~/.config/pve/kvm.env
AUTH="Authorization: PVEAPIToken=$PVE_TOKEN"

function detach_usb {
	vmid=$1
	usbid=$2
	curl -k -X PUT -H "$AUTH" \
		--data-urlencode "delete=$usbid" \
		"https://pve:8006/api2/json/nodes/$NODE/qemu/$vmid/config"
}

function attach_usb {
	vmid=$1
	usbid=$2
	dev=$3
	curl -k -X PUT -H "$AUTH" \
		--data-urlencode "$usbid=mapping=$3" \
		"https://pve:8006/api2/json/nodes/$NODE/qemu/$vmid/config"
}

# transfer the keyboard
detach_usb $VM_LINUX usb1
# attach_usb $VM_WIN11 usb1 Filco-Hakua-Keyboard
# attach_usb $VM_WIN11 usb1 NiZ-plum-X87-45g
attach_usb $VM_WIN11 usb1 NiZ-plum-X87-35g
# transfer the sound card
detach_usb $VM_LINUX usb2
# attach_usb $VM_WIN11 usb2 SoundBlasterX4

DP1=0x0f
HDMI1=0x11
HDMI2=0x12

# switch to win11 on HDMI2
ddcutil --model='AW2725Q' setvcp 60 $HDMI2
# ddcutil --model='PHL 279P1' setvcp 60 $HDMI2
# switch to win11 on DisplayPort-1
# ddcutil --model='DELL U2720Q' setvcp 60 $DP1
