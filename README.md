# GPD Win Mini 2025 — Bazzite backup and fresh-install kit

Backup of the working setup on JJ's black GPD Win Mini 2025, and the scripts that put the same tweaks back on a fresh Bazzite install.

`sudo ./install-all.sh` applies them. `sudo ./revert-all.sh` removes them. Both can be run from any working directory.

## Hardware and OS baseline

| | |
| --- | --- |
| Device | GPD Win Mini 2025 (`G1617-02`), black |
| CPU / GPU | AMD Ryzen AI 9 HX 370 / Radeon 890M |
| Memory | 64 GB LPDDR5X |
| Storage | 2 TB WD PC SN740 NVMe |
| Battery | 44.24 Wh |
| OS | Bazzite Deck 45, KDE Plasma 6 |
| Image | `ostree-image-signed:docker://ghcr.io/ublue-os/bazzite-deck:stable` |
| Version | `45.20261207` |
| Kernel | `7.3.6-ogc4.1.fc45.x86_64` |

## Pre-install firmware and BIOS checklist

Do this before installing Bazzite.

- Controller firmware `v1.24`, with stick and trigger recalibration.
- BIOS `v2.10` and EC `v2.07`, from the HX 370 package `Mini2025(365&370)_BIOS.V2.10_EC.V2.07.rar` (DROIX).
- BIOS settings:
  - `Battery Recharge Capacity Limit`: **80%**
  - `ACPI`: **Auto**
  - `Dedicated Graphics Memory`: **Medium (16 GB)**. This leaves 48 GB of system RAM, about 46 GiB visible to the OS.
  - `Secure Boot`: **Disabled**. With Secure Boot on, kernel lockdown blocks hibernation.
- Install media: use **Fedora Media Writer**. Ventoy fails with dracut hook errors on Bazzite. If the first boot asks to enroll the Universal Blue MOK key, enroll it.

## Bazzite 45 architecture

This image's handheld stack is Valve's `steamos-manager` (`steamosctl`), InputPlumber `0.84.0`, and OpenGamepadUI. OpenGamepadUI's default controller target is Steam Deck (`deck-uhid`). On this Mini, Gaming Mode uses Xbox Elite (`xbox-elite`) so Steam's native `Menu + A` opens the Quick Access Menu. This kit does not use Handheld Daemon (`hhd`).

Bazzite creates a 47 GB Btrfs hibernate swapfile at `/var/swap/swapfile`. The scripts do not create or resize it. Hibernation needs that file.

The stock 2025 InputPlumber profile leaves out the 2024 `touchpad_driver_2024` source block. Adding that block breaks cursor dragging in Gamescope ([Bazzite issue #5487](https://github.com/ublue-os/bazzite/issues/5487)). Leave `/etc/inputplumber/` stock. In Gaming Mode, click with the gamepad or with L1+R1.

## Tweaks in this kit

### 1. Power and thermal tuning

- `steamosctl set-tdp-limit 10` — default 10W TDP.
- `steamosctl set-cpu-boost-state 0` — CPU boost off.
- `winmini-power.service` writes AMD P-State `energy_performance_preference=power` on every boot.

Checked in Dark Souls Remastered at 5W TDP: about 11W total system draw, and about 3h45m estimated from 95% battery.

### 2. Always-hibernate (lid close, power button, Sleep)

- `/etc/systemd/logind.conf.d/99-winmini-hibernate.conf` hibernates on lid close, including external power and docked.
- `/etc/systemd/system/systemd-suspend.service.d/override.conf` points `systemd-suspend.service` at `systemd-sleep hibernate`.

Gaming Mode's power button and Steam's Sleep menu send a suspend request. The override runs hibernate for that request, on the same path as the lid switch. Checked mid-game in Dark Souls Remastered on kernel `7.3.6`: resume came back with no black screen.

### 3. Quick Access Menu shortcut (`Menu + A`)

Set this in Gaming Mode. It is an OpenGamepadUI controller target, and this kit installs no InputPlumber files for it.

1. Press `Menu + B` to open OpenGamepadUI.
2. Open **Gamepad / Input**.
3. Set the controller target from Steam Deck (`deck-uhid`) to **Xbox Elite (`xbox-elite`)**.

`deck-uhid` expects a dedicated Steam Deck `...` button. `xbox-elite` enables Steam's native `Menu + A` chord for the Quick Access Menu, with stock `/etc/inputplumber/` and no CapabilityMap override. An earlier InputPlumber `CapabilityMap` (`Guide + South` -> `QuickAccess`) made InputPlumber consume standalone `Menu` (`Guide`) and `A` (`South`), so those buttons stopped working on their own in Gaming Mode.

Checked on this Mini (`G1617-02`, Bazzite Deck 45) with `xbox-elite` and stock `/etc/inputplumber/`:

- `Menu + A` opens the Quick Access Menu.
- `Menu` alone opens the Steam menu.
- `A` stays A.
- `Menu + B` opens OpenGamepadUI.

Switch the OpenGamepadUI controller target back to `deck-uhid` to undo this.

### 4. Desktop Mode tips

These are not scripted.

- In KWalletManager, create or open the wallet named `kdewallet` and give it a blank password with Classic Blowfish encryption. Electron apps such as Grok Bot then keep their logins across reboots.
- If a popup offers to remove Fcitx5 and you only type English, dismiss the popup.

## Layout

```text
install-all.sh
revert-all.sh
configs/
  winmini-power.service
  99-winmini-hibernate.conf
  systemd-suspend-override.conf
scripts/
  setup-power.sh
  revert-power.sh
  setup-hibernate.sh
  revert-hibernate.sh
```

| Script | Installs | Removes |
| --- | --- | --- |
| `setup-power.sh` / `revert-power.sh` | `/etc/systemd/system/winmini-power.service`; TDP 10W; boost off | unit removed; EPP `balance_performance`; boost on; TDP 28W |
| `setup-hibernate.sh` / `revert-hibernate.sh` | logind drop-in and `systemd-suspend.service` override | both drop-ins |

`steamosctl` is applied as the user who ran `sudo`, on that user's D-Bus session. If that session is not available, the power script prints the `steamosctl` commands and continues. Run the printed commands in a desktop terminal as your user.

## Fresh install

Firmware, BIOS, and the Bazzite install come first (see the checklist above). Then, from a logged-in desktop session on the Mini:

```bash
git clone https://github.com/jjpainter1/gpd-win-mini-2025-bazzite.git
cd gpd-win-mini-2025-bazzite
sudo ./install-all.sh
```

The path can be anywhere. `sudo /path/to/gpd-win-mini-2025-bazzite/install-all.sh` works from any working directory.

`install-all.sh` runs, in order:

1. `scripts/setup-power.sh`
2. `scripts/setup-hibernate.sh`

Re-running it is safe. It overwrites the same files and restarts the same units.

After it finishes:

1. In Gaming Mode, press `Menu + B`, open OpenGamepadUI, then Gamepad / Input, and set the controller target to Xbox Elite (`xbox-elite`). See tweak 3.
2. Do the two Desktop Mode steps in tweak 4 (KDE Wallet and the Fcitx5 popup).

If the power script prints `steamosctl` commands, run them as your user:

```bash
steamosctl set-cpu-boost-state 0
steamosctl set-tdp-limit 10
```

## Revert

```bash
sudo ./revert-all.sh
```

`revert-all.sh` runs, in order:

1. `scripts/revert-hibernate.sh`
2. `scripts/revert-power.sh`

Power revert restores CPU boost (`steamosctl set-cpu-boost-state 1`), a 28W TDP limit (`steamosctl set-tdp-limit 28`), and AMD P-State EPP `balance_performance`. If `steamosctl` is not reachable under sudo, the script prints those two commands.

The Xbox Elite controller target is a Gaming Mode setting. `revert-all.sh` leaves it as you set it. Switch OpenGamepadUI back to `deck-uhid` to undo tweak 3.

### Per-module commands

```bash
sudo ./scripts/setup-power.sh
sudo ./scripts/revert-power.sh

sudo ./scripts/setup-hibernate.sh
sudo ./scripts/revert-hibernate.sh
```
