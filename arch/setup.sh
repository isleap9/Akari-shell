#!/usr/bin/env bash
# Turns an empty disk, or the free space beside Windows, into Arch Linux with the Akari desktop.
# Runs on the official Arch ISO. install.sh starts it there, so you don't have to.
# It asks everything first, and changes nothing before you type the name of the disk.
set -Eeuo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$here/arch/ui.sh"
repo="${AKARI_REPO:-https://github.com/isleap9/Akari-shell}"
branch="${AKARI_BRANCH:-main}"
log=/tmp/akari-install.log
root=/mnt
stage=questions
how="" boot_id="" root_id=""   # set once there are partitions
starts=no                      # yes as soon as the new system can boot
GiB=$((1024 * 1024 * 1024))
smallest=$((30 * GiB))

# The steps of the progress screen, in order. Each one starts with a call of ui_next.
plan=("Getting ready" "Preparing the disk" "Installing the base system" "Setting up the system"
  "Installing the kernel and the boot menu" "Installing the desktop, the long part" "Turning on snapshots")

die() { ui_rest; ui_close; printf '\n%s%s%s\n' "$uRed" "$*" "$uN" >/dev/tty; exit 1; }
oops() {
  local code=$?
  trap - ERR
  trap '' INT TERM   # cleaning up isn't interrupted
  ui_rest; ui_close
  if [ "$stage" != questions ]; then
    { echo; tail -n 15 "$log"; } >/dev/tty
    if [ "$starts" = no ]; then give_back; fi
  fi
  {
    printf '\n%sStopped while working on: %s (line %s).%s\n' "$uRed" "$stage" "$1" "$uN"
    if [ "$stage" = questions ]; then echo "Nothing was changed."
    elif [ "$starts" = yes ]; then echo "The new system starts already, but it isn't finished. The log is in $log."
    else echo "The log is in $log. You can start again."; fi
  } >/dev/tty
  if ((code == 0)); then code=1; fi
  exit "$code"
}
# Beside other partitions, a failed try may not keep the free space, or the next one has none.
give_back() {
  local id p parts=()
  umount -R "$root" 2>/dev/null || umount -Rl "$root" 2>/dev/null || true
  if [ -e /dev/mapper/akari ]; then cryptsetup close akari || true; fi
  if [ "$how" != beside ]; then return; fi
  # Both are looked up first, because their links go away for a moment when one is deleted.
  for id in "$root_id" "$boot_id"; do
    p="$(readlink -e "/dev/disk/by-partuuid/$id" || true)"
    if [ "$id" ] && [ -b "$p" ]; then parts+=("$(cat "/sys/class/block/${p##*/}/partition")"); fi
  done
  for p in "${parts[@]}"; do sgdisk -d "$p" "$disk" || true; done
  partprobe "$disk" || true
}
trap 'oops $LINENO' ERR
trap 'oops $LINENO' INT TERM

# --- is this the right place ---
((EUID == 0)) || die "Run this as root, on the Arch ISO."
[ -d /run/archiso ] || die "This is for the Arch ISO. On a system that is already installed, run install.sh."
grep -qx 'ID=arch' /etc/os-release || die "This needs the official Arch ISO, from https://archlinux.org/download."
[ "$(uname -m)" = x86_64 ] || die "This only works on 64-bit PCs."
[ "$(cat /sys/firmware/efi/fw_platform_size 2>/dev/null || true)" = 64 ] ||
  die "The ISO was started in legacy BIOS mode. Turn on UEFI in the firmware settings, and start the stick's UEFI entry."
curl -fsS -o /dev/null --max-time 15 https://archlinux.org ||
  die "No internet. Plug in a cable, or connect with: iwctl station wlan0 connect <name>"

# --- disks ---
# The Microsoft boot files on a partition, or nothing.
windows_file() {
  local dir=/run/akari-look file=""
  mkdir -p "$dir"
  if mount -o ro "$1" "$dir" 2>/dev/null; then
    file="$(find "$dir" -maxdepth 4 -ipath '*/EFI/Microsoft/Boot/bootmgfw.efi' -printf '%P' -quit)"
    umount "$dir"
  fi
  printf %s "$file"
}
esps() { lsblk -nrpo NAME,PARTTYPE "$@" | awk 'tolower($2) == "c12a7328-f81f-11d2-ba4b-00a0c93ec93b" { print $1 }'; }
has_windows() {
  local p
  if lsblk -nro FSTYPE "$1" | grep -qiE '^(ntfs|bitlocker)$'; then return 0; fi
  for p in $(esps "$1"); do if [ -n "$(windows_file "$p")" ]; then return 0; fi; done
  return 1
}
# Start and end sector of the biggest gap, and its size in bytes.
gap() {
  local s e size
  [ "$(blkid -p -s PTTYPE -o value "$1" 2>/dev/null || true)" = gpt ] || { echo "0 0 0"; return; }
  s="$(sgdisk -F "$1" 2>/dev/null | tail -n 1)"; e="$(sgdisk -E "$1" 2>/dev/null | tail -n 1)"
  size="$(blockdev --getss "$1")"
  if [[ "$s" =~ ^[0-9]+$ && "$e" =~ ^[0-9]+$ ]] && ((e > s)); then echo "$s $e $(((e - s + 1) * size))"; else echo "0 0 0"; fi
}
human() { numfmt --to=iec --suffix=B "$1"; }

umount -R "$root" 2>/dev/null || true
if [ -e /dev/mapper/akari ]; then cryptsetup close akari; fi

live="$(findmnt -no SOURCE /run/archiso/bootmnt 2>/dev/null || true)"
live="$(lsblk -nrspo NAME,TYPE "$live" 2>/dev/null | awk '$2 == "disk" { print $1; exit }' || true)"
disks=()
while read -r name type ro size; do
  if [ "$type" != disk ] || [ "$ro" != 0 ] || [ "$name" = "$live" ] || ((size < smallest)); then continue; fi
  [[ "$name" == /dev/zram* ]] || disks+=("$name")
done < <(lsblk -dnrbpo NAME,TYPE,RO,SIZE)
((${#disks[@]})) || die "There is no disk of at least $(human $smallest) to install on."

# --- the questions --- (each one is a function that sets go to next or back)
size_of() { lsblk -dno SIZE,MODEL "$1" | sed -E 's/ +/ /g; s/^ | $//g'; }

ask_keymap() {
  mapfile -t ui_value < <(localectl list-keymaps); ui_label=("${ui_value[@]}")
  ui_list keymap "Which keyboard layout?" "Such as us, uk, de or it. It works right away, so passwords come out right." find
  if [ "$go" = next ]; then loadkeys "$keymap" >/dev/null 2>&1 || true; fi
}
about_disk() {
  lsblk -no NAME,SIZE,FSTYPE,LABEL "$1" | tail -n +2
  if [[ " ${windows[*]} " == *" $1 "* ]]; then echo "Has Windows or Windows files on it"; fi
}
ask_disk() {
  local d
  while :; do
    ui_value=("${disks[@]}"); ui_label=()
    for d in "${disks[@]}"; do ui_label+=("$(printf '%-14s %s' "$d" "$(size_of "$d")")"); done
    ui_about=about_disk
    ui_list disk "Where should Akari go?" "Nothing is written to a disk before the very end."
    if [ "$go" = back ]; then return 0; fi
    if ! lsblk -nro MOUNTPOINTS "$disk" | grep -q .; then break; fi
    ui_error="$disk is in use. Unmount it first, or take another one."
  done
}
# Free space, or everything? Skipped when there is nothing to choose or to lose.
ask_space() {
  local sure=back
  read -r first last room < <(gap "$disk")
  if ((room >= smallest)) && lsblk -nro TYPE "$disk" | grep -qx part; then
    ui_value=(beside erase)
    ui_label=("Use the $(human "$room") of free space, and keep everything else" "Erase all of $disk")
    if [ "$how" != erase ] || [ "$asked_space" != "$disk" ]; then how=beside; fi
    ui_list how "How much of $disk?" "There is room beside what is already on it."
    if [ "$go" = next ]; then asked_space="$disk"; fi
  elif [[ " ${windows[*]} " == *" $disk "* ]]; then
    ui_value=(back erase); ui_label=("Go back" "Erase all of $disk, with Windows and its files")
    ui_list sure "This would erase Windows" "There isn't $(human $smallest) of free space on $disk. To keep Windows: start it, shrink its partition in Disk Management, and leave the space empty."
    if [ "$sure" = back ]; then go=back; fi
    how=erase
  else how=erase; fi
}
ask_zone() {
  mapfile -t ui_value < <(timedatectl list-timezones); ui_label=("${ui_value[@]}")
  ui_list zone "Which time zone?" "Type a city near you." find
}
ask_lang() {
  mapfile -t ui_value < <(awk '$2 == "UTF-8" { print $1 }' /usr/share/i18n/SUPPORTED); ui_label=("${ui_value[@]}")
  ui_list lang "Which language?" "For programs, dates and numbers. it_IT is Italian in Italy, for example." find
}
ask_user() {
  while :; do
    ui_input user "What is your user name?" "The name you log in with."
    if [ "$go" = back ]; then return 0; fi
    if [[ ! "$user" =~ ^[a-z_][a-z0-9_-]{0,30}$ ]]; then ui_error="Use small letters, digits, - and _, and start with a letter."
    elif getent passwd "$user" >/dev/null || getent group "$user" >/dev/null; then ui_error="The system uses that name itself."
    else return 0; fi
  done
}
ask_pass() { ui_secret pass "Pick a password" "For logging in, and for installing things later."; }
ask_host() {
  while :; do
    ui_input host "What is this computer called?" "Other devices in your network see this name."
    if [ "$go" = back ] || [[ "$host" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]]; then return 0; fi
    ui_error="Use letters, digits and -."
  done
}
ask_crypt() {
  while :; do
    ui_value=(no same own); ui_label=("No" "Yes, with the password of my account" "Yes, with a password of its own")
    ui_list crypting "Encrypt the disk?" "Then nobody can read it without the password, which it asks for at every start."
    if [ "$go" = back ] || [ "$crypting" != own ]; then return 0; fi
    ui_secret disk_pass "Pick a password for the disk" "It asks for this one at every start."
    if [ "$go" = next ]; then return 0; fi
  done
}
ask_extras() {
  ui_value=(apps games); ui_label=("Apps: Chrome, VS Code, Discord, Spotify, Thunar, Firefox" "Games: Steam, Wine and what games need")
  ui_checks "Anything extra?" "These install by themselves after the first start."
}
# Everything at a glance. Enter on a line goes back to that question.
ask_review() {
  local on=install where typed=""
  while :; do
    if [ "$how" = erase ]; then where="ALL of $disk is erased, $(size_of "$disk")"; else where="$(human "$room") of free space on $disk, the rest stays"; fi
    ui_value=(install disk keymap zone lang user pass host crypt extras stop)
    ui_label=("Install now"
      "Disk        $where" "Keyboard    $keymap" "Time zone   $zone" "Language    $lang"
      "User name   $user" "Password    set" "Computer    $host"
      "Encrypted   $([ "$crypting" = no ] && echo no || echo yes)" "Extras      apps $apps, games $games"
      "Stop, and change nothing")
    ui_list on "Is this right?" "Pick a line to change it."
    if [ "$go" = back ]; then return 0; fi
    case "$on" in
      install) ;;
      stop) die "Nothing was changed." ;;
      *) jump="$on"; return 0 ;;
    esac
    ui_error=""
    while :; do
      ui_input typed "Type ${disk#/dev/} to start" "$where. After this there is no way back."
      if [ "$go" = back ]; then break; fi
      if [ "$typed" = "${disk#/dev/}" ]; then return 0; fi
      ui_error="That isn't ${disk#/dev/}."
    done
  done
}

keymap=us disk="${disks[0]}" zone=UTC lang=en_US.UTF-8 user="" pass="" host=akari crypting=no disk_pass="" apps=yes games=yes
asked_space="" jump="" changing=""
ui_open
ui_wait "Looking at your disks"
windows=()
for d in "${disks[@]}"; do if has_windows "$d"; then windows+=("$d"); fi; done

questions=(keymap disk space zone lang user pass host crypt extras review)
last_one=$((${#questions[@]} - 1)) at=0
while ((at <= last_one)); do
  q="${questions[at]}"; ui_at=$((at + 1)); ui_of=${#questions[@]}
  "ask_$q"
  if [ "$jump" ]; then   # from the review to one question
    for i in "${!questions[@]}"; do if [ "${questions[i]}" = "$jump" ]; then at="$i"; fi; done
    jump="" changing=yes
  elif [ "$changing" ]; then   # and straight back. A disk always goes past the question about its space
    case "$q $go" in
      disk*) at=$((at + 1)); go=next ;;
      "space back") at=$((at - 1)) ;;
      *) at=$last_one; changing="" ;;
    esac
  elif [ "$go" = next ]; then at=$((at + 1))
  elif ((at > 0)); then at=$((at - 1)); fi
done
crypt=yes
case "$crypting" in no) crypt=no ;; same) disk_pass="$pass" ;; esac

# ============================== from here on it runs by itself ==============================
exec >>"$log" 2>&1 </dev/null
SECONDS=0
ui_work "Installing Akari" "$log" "${plan[@]}"
images_again() { :; }   # redefined once there is something to undo
trap 'rm -f "$root/etc/sudoers.d/zz-akari-install"; images_again; ui_rest; ui_close' EXIT

stage="the package keys"; ui_next
timedatectl set-ntp true || true
for _ in {1..90}; do   # the ISO makes its keys in the background
  if [ "$(systemctl show -P ActiveState pacman-init.service)" != activating ]; then break; fi
  sleep 1
done
sed -i -E 's/^#?ParallelDownloads.*/ParallelDownloads = 12/' /etc/pacman.conf
pacman -Sy --noconfirm --needed archlinux-keyring

stage="the partitions"; ui_next
boot_id="$(uuidgen)"; root_id="$(uuidgen)"
sector="$(blockdev --getss "$disk")"
if [ "$how" = erase ]; then
  for p in $(lsblk -nrpo NAME,TYPE "$disk" | awk '$2 == "part" { print $1 }'); do wipefs -af "$p"; done
  wipefs -af "$disk"
  sgdisk --zap-all "$disk"
  sgdisk --clear "$disk"
  read -r first last room < <(gap "$disk")
fi
# Kernels of old snapshots are kept here too, so it has to be roomy.
if ((room >= 60 * GiB)); then boot_size=$((4 * GiB)); else boot_size=$((2 * GiB)); fi
mid=$((first + boot_size / sector))
sgdisk -n "0:$first:$((mid - 1))" -t 0:ef00 -c 0:akari-boot -u "0:$boot_id" "$disk"
sgdisk -n "0:$mid:$last" -t 0:8304 -c 0:akari-root -u "0:$root_id" "$disk"
partprobe "$disk" || true
udevadm settle
for _ in {1..20}; do [ -e "/dev/disk/by-partuuid/$root_id" ] && [ -e "/dev/disk/by-partuuid/$boot_id" ] && break; sleep 0.5; done
boot_part="$(readlink -f "/dev/disk/by-partuuid/$boot_id")"
root_part="$(readlink -f "/dev/disk/by-partuuid/$root_id")"
[ -b "$boot_part" ] && [ -b "$root_part" ]

stage="the file systems"
wipefs -af "$boot_part" "$root_part"
mkfs.fat -F 32 -n AKARI_BOOT "$boot_part"
fs="$root_part"
if [ "$crypt" = yes ]; then
  printf %s "$disk_pass" | cryptsetup luksFormat --batch-mode --type luks2 --key-file - "$root_part"
  printf %s "$disk_pass" | cryptsetup open --key-file - "$root_part" akari
  fs=/dev/mapper/akari
fi
mkfs.btrfs -f -L akari "$fs"
mount "$fs" "$root"
# What a rollback shouldn't take back has a subvolume of its own.
for s in @ @home @root @srv @log @cache @tmp; do btrfs subvolume create "$root/$s"; done
umount "$root"
opts=noatime,compress=zstd
mount -o "$opts,subvol=@" "$fs" "$root"
put() { mount --mkdir -o "$opts,subvol=$1" "$fs" "$root$2"; }
put @home /home; put @root /root; put @srv /srv; put @log /var/log; put @cache /var/cache; put @tmp /var/tmp
chmod 700 "$root/root"; chmod 1777 "$root/var/tmp"
mount --mkdir -o fmask=0077,dmask=0077 "$boot_part" "$root/boot"

stage="the base system"; ui_next
base=(base sudo git base-devel btrfs-progs dosfstools networkmanager wireless-regdb zram-generator
  efibootmgr nano man-db fish bash-completion xdg-user-dirs mkinitcpio)
case "$(grep -m1 '^vendor_id' /proc/cpuinfo)" in *GenuineIntel*) base+=(intel-ucode) ;; *AuthenticAMD*) base+=(amd-ucode) ;; esac
for v in /sys/bus/pci/devices/*; do
  if [[ "$(cat "$v/class")" != 0x03* ]]; then continue; fi
  case "$(cat "$v/vendor")" in
    0x1002) base+=(mesa vulkan-radeon) ;;
    0x8086) base+=(mesa vulkan-intel intel-media-driver) ;;
    0x10de) ;;   # install.sh takes care of NVIDIA
    *) base+=(mesa vulkan-swrast) ;;
  esac
done
pacstrap -K "$root" "${base[@]}"
genfstab -U "$root" >> "$root/etc/fstab"

stage="the settings"; ui_next
in_root() { arch-chroot "$root" "$@"; }
ln -sfn "/usr/share/zoneinfo/$zone" "$root/etc/localtime"
in_root hwclock --systohc || true
for l in en_US.UTF-8 "$lang"; do grep -qxF "$l UTF-8" "$root/etc/locale.gen" || echo "$l UTF-8" >> "$root/etc/locale.gen"; done
in_root locale-gen
echo "LANG=$lang" > "$root/etc/locale.conf"
echo "KEYMAP=$keymap" > "$root/etc/vconsole.conf"
echo "$host" > "$root/etc/hostname"
printf '127.0.0.1 localhost\n::1 localhost\n127.0.1.1 %s\n' "$host" >> "$root/etc/hosts"
printf '[zram0]\nzram-size = min(ram / 2, 8192)\ncompression-algorithm = zstd\n' > "$root/etc/systemd/zram-generator.conf"

# The same layout for the login screen and the desktop.
read -r xkb variant < <(awk -v k="$keymap" '$1 == k { print $2, ($4 == "-" ? "" : $4); f = 1; exit } END { if (!f) print "us" }' /usr/share/systemd/kbd-model-map) || true
mkdir -p "$root/etc/X11/xorg.conf.d"
cat > "$root/etc/X11/xorg.conf.d/00-keyboard.conf" <<TEXT
Section "InputClass"
  Identifier "system-keyboard"
  MatchIsKeyboard "on"
  Option "XkbLayout" "$xkb"
  Option "XkbVariant" "$variant"
EndSection
TEXT

in_root useradd -m -G wheel -s /usr/bin/fish "$user"
printf '%s:%s\n' "$user" "$pass" | in_root chpasswd
in_root passwd -l root
echo '%wheel ALL=(ALL:ALL) ALL' > "$root/etc/sudoers.d/10-wheel"
chmod 440 "$root/etc/sudoers.d/10-wheel"
in_root systemctl enable NetworkManager systemd-timesyncd fstrim.timer

stage="the kernel and Limine"; ui_next
# CachyOS's repository goes last, so it only gives what Arch doesn't have: the Limine tools and yay.
cp "$here/arch/cachyos.gpg" "$root/root/cachyos.gpg"
in_root pacman-key --add /root/cachyos.gpg
in_root pacman-key --lsign-key 882DCFE48E2051D48E2562ABF3B607488DB35A47
rm "$root/root/cachyos.gpg"
if [ "$games" = yes ]; then sed -i '/^#\[multilib\]/,/^#Include/s/^#//' "$root/etc/pacman.conf"; fi
sed -i -E 's/^#?ParallelDownloads.*/ParallelDownloads = 12/' "$root/etc/pacman.conf"
# While this runs, pacman doesn't make the boot image after every other package. It is made once, further down.
install -d "$root/etc/akari-no-image"
ln -sf /dev/null "$root/etc/akari-no-image/90-mkinitcpio-install.hook"
sed -i 's|^\[options\]|&\nHookDir = /etc/pacman.d/hooks/\nHookDir = /etc/akari-no-image/|' "$root/etc/pacman.conf"
images_again() {
  if [ ! -e "$root/etc/pacman.conf" ]; then return; fi
  sed -i -E '/^HookDir = \/etc\/(pacman.d\/hooks|akari-no-image)\/$/d' "$root/etc/pacman.conf"
  rm -rf "$root/etc/akari-no-image"
}
cat >> "$root/etc/pacman.conf" <<'TEXT'

# Keep this one last: then it only gives packages that Arch itself doesn't have.
[cachyos]
Server = https://mirror.cachyos.org/repo/$arch/$repo
Server = https://cdn77.cachyos.org/repo/$arch/$repo
TEXT

hooks="base systemd autodetect microcode modconf kms keyboard sd-vconsole block"
line="quiet rw zswap.enabled=0 rootflags=subvol=/@"
if [ "$crypt" = yes ]; then
  hooks+=" sd-encrypt"
  id="$(blkid -s UUID -o value "$root_part")"
  line+=" rd.luks.name=$id=akari rd.luks.options=$id=discard root=/dev/mapper/akari"
else
  line+=" root=UUID=$(blkid -s UUID -o value "$fs")"
fi
# The last hook lets you start a snapshot, which is read-only.
mkdir -p "$root/etc/mkinitcpio.conf.d"
echo "HOOKS=($hooks filesystems fsck sd-btrfs-overlayfs)" > "$root/etc/mkinitcpio.conf.d/akari.conf"
cat > "$root/etc/default/limine" <<TEXT
ESP_PATH="/boot"
KERNEL_CMDLINE[default]+="$line"
BOOT_ORDER="*, *lts, *fallback, Snapshots"
ENABLE_LIMINE_FALLBACK=yes
FIND_BOOTLOADERS=no
TEXT
cat > "$root/boot/limine.conf" <<'TEXT'
timeout: 5
default_entry: Arch Linux/linux
remember_last_entry: yes
interface_branding: Akari
interface_branding_colour: d0bcff
interface_help_colour: d0bcff
term_background: 00141218
term_foreground: e6e0e9
term_palette: 141218;f2b8b5;b5ccba;e7c08e;b0c6ff;d0bcff;a5d0da;e6e0e9
term_palette_bright: 49454f;f2b8b5;b5ccba;e7c08e;b0c6ff;d0bcff;a5d0da;ffffff
TEXT
[ -s "$root/etc/machine-id" ] || in_root systemd-machine-id-setup
in_root pacman -Syu --noconfirm --needed linux linux-firmware sof-firmware limine limine-mkinitcpio-hook limine-snapper-sync snapper yay
in_root limine-update      # the boot image, its entry and the fallback loader
in_root limine-install     # and the firmware's boot list
grep -qE '^ *(kernel_)?cmdline:.*subvol=/@' "$root/boot/limine.conf"
starts=yes

stage="Windows"
count=0
for p in $(esps); do
  if [ "$p" = "$boot_part" ]; then continue; fi
  file="$(windows_file "$p")"
  if [ -z "$file" ]; then continue; fi
  count=$((count + 1)); name="Windows"; if ((count > 1)); then name="Windows $count"; fi
  printf '\n/%s\n  comment: On %s\n  protocol: efi\n  path: guid(%s):/%s\n' \
    "$name" "$(lsblk -dno PKNAME "$p")" "$(blkid -p -s PART_ENTRY_UUID -o value "$p")" "$file" >> "$root/boot/limine.conf"
  echo "Added $name from $p to the boot menu."
done

stage="the desktop"; ui_next
home="$root/home/$user"
# The settings app reads this, so the desktop starts with your keyboard layout.
in_root install -d -o "$user" -g "$user" "/home/$user/.config" "/home/$user/.config/akari" "/home/$user/.local" "/home/$user/.local/share"
printf '{ "keyboard": { "layout": "%s", "layout2": "%s", "variant": "%s" } }\n' \
  "${xkb%%,*}" "$([[ "$xkb" == *,* ]] && cut -d, -f2 <<<"$xkb")" "${variant%%,*}" > "$home/.config/akari/settings.json"
in_root chown "$user:$user" "/home/$user/.config/akari/settings.json"
as_user() {
  in_root runuser -u "$user" -- env -C "/home/$user" HOME="/home/$user" USER="$user" LOGNAME="$user" SHELL=/usr/bin/fish LANG=C.UTF-8 "$@"
}
place=".local/share/akari-shell"
as_user git clone -b "$branch" "$repo" "$place"
# Building from the AUR asks for sudo again and again, so it is open while this runs. The trap takes it away.
echo "$user ALL=(ALL:ALL) NOPASSWD: ALL" > "$root/etc/sudoers.d/zz-akari-install"
chmod 440 "$root/etc/sudoers.d/zz-akari-install"
desktop=ok
as_user AKARI_AUTO=1 AKARI_APPS="$apps" AKARI_GAMES="$games" AKARI_LATER="/home/$user/.akari-later" bash "$place/install.sh" || desktop=failed
rm -f "$root/etc/sudoers.d/zz-akari-install"
images_again
# Only the NVIDIA driver changes what belongs in the boot image.
if in_root pacman -Qq nvidia-utils >/dev/null 2>&1; then in_root limine-mkinitcpio; fi

stage="the apps for later"
if [ -s "$home/.akari-later" ]; then
  install -Dm644 "$home/.akari-later" "$root/var/lib/akari-apps/packages"
  install -Dm755 "$here/arch/apps.sh" "$root/usr/local/lib/akari/apps.sh"
  cat > "$root/etc/systemd/system/akari-apps.service" <<TEXT
[Unit]
Description=Install the apps picked during the Akari installation
ConditionPathExists=/var/lib/akari-apps/packages

[Service]
ExecStart=/usr/local/lib/akari/apps.sh $user
Nice=10
IOSchedulingClass=idle

[Install]
WantedBy=multi-user.target
TEXT
  in_root systemctl enable akari-apps.service
fi
rm -f "$home/.akari-later"

stage="the snapshots"; ui_next
in_root snapper --no-dbus -c root create-config /
in_root snapper --no-dbus -c root set-config TIMELINE_CREATE=no NUMBER_LIMIT=10 NUMBER_LIMIT_IMPORTANT=5
in_root pacman -S --noconfirm --needed snap-pac     # last, so that it makes no snapshots of a half finished system
in_root systemctl enable snapper-cleanup.timer limine-snapper-sync.service

stage="the end"
in_root gpgconf --kill all || true
install -m600 "$log" "$root/var/log/akari-install.log"
sync
umount -R "$root" || umount -Rl "$root"
if [ "$crypt" = yes ]; then cryptsetup close akari || true; fi

took="$((SECONDS / 60)) min $((SECONDS % 60)) s"
ui_rest
if [ "$desktop" = ok ]; then title="Akari is installed" text="It took $took. Take the stick out and restart: $user can log in right away."
else
  title="Arch is installed, but the desktop didn't finish"
  text="Restart, log in as $user, connect with nmtui, and run: bash ~/$place/install.sh
What went wrong is in /var/log/akari-install.log."
fi
ui_value=(yes no) ui_label=("Restart now" "Stay here, in the terminal") restart=yes
ui_list restart "$title" "$text"
ui_close
if [ "$restart" = yes ] && [ "$go" = next ]; then systemctl reboot; fi
