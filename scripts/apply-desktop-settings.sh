#!/usr/bin/env bash
set -Eeuo pipefail

if [[ -n "${XDG_CONFIG_HOME:-}" ]]; then
  config_root="$XDG_CONFIG_HOME"
else
  config_root="${HOME:-/root}/.config"
fi

channel_root="$config_root/xfce4/xfconf/xfce-perchannel-xml"
mkdir -p "$channel_root"

for channel in xfce4-panel xsettings xfce4-desktop thunar xfwm4 xfce4-keyboard-shortcuts; do
  source_file="/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/$channel.xml"
  if [[ -r "$source_file" && ! -f "$channel_root/$channel.xml" ]]; then
    cp "$source_file" "$channel_root/$channel.xml"
  fi
done

mkdir -p "$HOME/Desktop" "$config_root/autostart"
if [[ -r /etc/skel/Desktop/thunar.desktop ]]; then
  cp -n /etc/skel/Desktop/thunar.desktop "$HOME/Desktop/thunar.desktop" 2>/dev/null || true
fi
if [[ -r /etc/skel/Desktop/xfce4-terminal.desktop ]]; then
  cp -n /etc/skel/Desktop/xfce4-terminal.desktop "$HOME/Desktop/xfce4-terminal.desktop" 2>/dev/null || true
fi
if [[ -r /etc/skel/.config/autostart/shadhin-desktop-settings.desktop ]]; then
  cp -n /etc/skel/.config/autostart/shadhin-desktop-settings.desktop \
    "$config_root/autostart/shadhin-desktop-settings.desktop" 2>/dev/null || true
fi
