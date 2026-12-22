#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $# -ne 1 || ! -d "$1" ]]; then
  printf 'Usage: %s SHADHIN-PAYLOAD-DIRECTORY\n' "$0" >&2
  exit 2
fi

payload_dir="$1"
copy_file() {
  local source="$1"
  local destination="$2"
  [[ -f "$source" ]] || {
    printf 'ERROR: required installer payload file is missing: %s\n' "$source" >&2
    exit 1
  }
  install -D -m 0644 "$source" "$destination"
}

copy_file "$payload_dir/branding/boot/os-release" /usr/lib/os-release
ln -sfn ../usr/lib/os-release /etc/os-release
copy_file "$payload_dir/branding/boot/issue" /etc/issue
copy_file "$payload_dir/branding/boot/issue.net" /etc/issue.net

copy_file "$payload_dir/system/hostname/hostname" /etc/hostname
copy_file "$payload_dir/system/hostname/hosts" /etc/hosts
copy_file "$payload_dir/system/defaults/locale" /etc/default/locale
copy_file "$payload_dir/system/defaults/locale.gen" /etc/locale.gen
copy_file "$payload_dir/system/defaults/grub" /etc/default/grub
copy_file "$payload_dir/system/network/NetworkManager.conf" \
  /etc/NetworkManager/NetworkManager.conf
install -D -m 0644 "$payload_dir/system/network/10-shadhin-wifi-permissions.conf" \
  /etc/NetworkManager/conf.d/10-shadhin.conf
install -D -m 0440 "$payload_dir/system/security/sudoers-shadhin" \
  /etc/sudoers.d/shadhin
copy_file "$payload_dir/system/udev/70-shadhin-usb.rules" \
  /etc/udev/rules.d/70-shadhin-usb.rules

install -D -m 0644 "$payload_dir/branding/wallpaper/shadhin-bangla-os.svg" \
  /usr/share/backgrounds/shadhin-bangla-os.svg
install -D -m 0644 "$payload_dir/branding/logo/shadhin-bangla-os.svg" \
  /usr/share/icons/hicolor/scalable/apps/shadhin-bangla-os.svg
install -D -m 0644 "$payload_dir/branding/logo/shadhin-bangla-os.svg" \
  /usr/share/pixmaps/shadhin-bangla-os.svg
install -D -m 0644 "$payload_dir/branding/installer/firefox.desktop" \
  /usr/share/applications/shadhin-firefox.desktop

for channel in xfce4-panel xsettings xfce4-desktop thunar xfwm4 xfce4-keyboard-shortcuts; do
  case "$channel" in
    xfce4-panel) source="$payload_dir/desktop/xfce/panel/$channel.xml" ;;
    xfwm4) source="$payload_dir/desktop/xfce/window-manager/$channel.xml" ;;
    *) source="$payload_dir/desktop/xfce/settings/$channel.xml" ;;
  esac
  install -D -m 0644 "$source" \
    "/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/$channel.xml"
  install -D -m 0644 "$source" \
    "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/$channel.xml"
done

install -D -m 0755 "$payload_dir/installer/scripts/create-user.sh" \
  /usr/local/bin/shadhin-create-user
install -D -m 0755 "$payload_dir/scripts/apply-desktop-settings.sh" \
  /usr/local/bin/shadhin-desktop-settings
install -D -m 0644 "$payload_dir/desktop/autostart/shadhin-desktop-settings.desktop" \
  /etc/skel/.config/autostart/shadhin-desktop-settings.desktop
install -D -m 0644 "$payload_dir/desktop/lightdm/50-shadhin.conf" \
  /etc/lightdm/lightdm.conf.d/50-shadhin.conf
install -D -m 0644 "$payload_dir/desktop/xfce/shortcuts/thunar.desktop" \
  /etc/skel/Desktop/thunar.desktop
install -D -m 0644 "$payload_dir/desktop/xfce/shortcuts/xfce4-terminal.desktop" \
  /etc/skel/Desktop/xfce4-terminal.desktop
install -D -m 0644 "$payload_dir/branding/installer/firefox.desktop" \
  /etc/skel/Desktop/firefox-esr.desktop
install -D -m 0644 "$payload_dir/branding/installer/firefox-policies.json" \
  /etc/firefox/policies/policies.json

install -D -m 0755 "$payload_dir/branding/grub/shadhin-bangla-os-grub.cfg" \
  /etc/grub.d/09_shadhin-bangla-os

ln -sfn "/usr/share/zoneinfo/Asia/Dhaka" /etc/localtime
printf '%s\n' 'Asia/Dhaka' > /etc/timezone
locale-gen
update-locale LANG=en_US.UTF-8
systemctl set-default graphical.target
systemctl enable NetworkManager.service lightdm.service
update-grub

rm -rf -- "$payload_dir"
printf 'Shadhin Bangla OS target configuration applied.\n'
