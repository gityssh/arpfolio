# ARPfolio

**Discover devices on your local network, remember them by MAC address, and connect to headless Linux systems over SSH.**

ARPfolio is a Bash command-line tool for developers and makers who work with Raspberry Pi boards, development boards, single-board computers, servers, and other headless systems. It uses a device's network-interface MAC address to recognize it even when DHCP assigns it a different IP address.

## Features

- Discover IPv4 devices on your local network with `arp-scan`.
- Check configured SSH ports with Nmap.
- Save friendly device names against MAC addresses.
- Store multiple SSH accounts and choose a default account per device.
- Rediscover a device before connecting, so SSH uses its current IP address.
- Report IP changes and avoid connecting through stale IP addresses.
- Detect ambiguous IP/MAC mappings and block unsafe connection attempts.
- Keep SSH passwords and private keys out of ARPfolio's registry.

> ARPfolio discovers devices on the same Layer-2 network (typically your current LAN or VLAN). It does not discover devices across routers or separate VLANs.


<img width="778" height="978" alt="WhatsApp Image 2026-12-31 at 12 40 25 AM" src="https://github.com/user-attachments/assets/dcaf3d0e-fdd7-4bb5-912a-8855f70eb6f5" />


## Requirements

- Linux and **Bash 4.3 or newer**
- `iproute2` (`ip` command)
- `arp-scan`
- `nmap`
- `util-linux` (`flock` command)
- OpenSSH **client** (`ssh` command)
- `sudo` for running ARP discovery as a normal user
- Standard utilities such as `awk`, `sort`, `date`, `sed`, and `coreutils`

The OpenSSH client is needed on the computer running ARPfolio. The target device must have an SSH server enabled and an account you are authorized to use.

### Install dependencies

Use the package command for your distribution. Package availability can vary by release and enabled repositories.

**Debian / Ubuntu / Linux Mint**

```bash
sudo apt update
sudo apt install bash iproute2 arp-scan nmap openssh-client sudo util-linux gawk coreutils
```

**Fedora / RHEL / CentOS**

```bash
sudo dnf install bash iproute arp-scan nmap openssh-clients sudo util-linux gawk coreutils
```

On some RHEL-compatible systems, `arp-scan` may require an additional repository such as EPEL.

**Arch Linux / Manjaro**

```bash
sudo pacman -S --needed bash iproute2 arp-scan nmap openssh sudo util-linux gawk coreutils
```

**openSUSE**

```bash
sudo zypper install bash iproute2 arp-scan nmap openssh-clients sudo util-linux gawk coreutils
```

`arp-scan` may require the PackageHub repository, depending on your openSUSE release.

**Alpine Linux**

```bash
sudo apk add bash iproute2 arp-scan nmap openssh-client-default sudo flock gawk coreutils
```

Make sure Alpine's `community` repository is enabled for `arp-scan`.

## Install ARPfolio

Clone the repository:

```bash
git clone https://github.com/gityssh/ARPFolio.git
cd ARPFolio
```

Make the files executable and run the installer:

```bash
chmod +x arpfolio install.sh
./install.sh
```

By default, the installer places the command in `~/.local/bin/arpfolio`. Run it as your normal user, **without `sudo`**, for this user-level installation. The installer does not install the runtime dependencies; install those separately using the commands above.

Check the installation:

```bash
arpfolio --version
arpfolio --help
```

If `arpfolio` is not found, make sure `~/.local/bin` is in your `PATH`. For Bash, add this line to `~/.bashrc`, then run `source ~/.bashrc`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

To replace an existing installation, run `./install.sh --force`. For other installation locations, see `./install.sh --help`.

## Quick start

### 1. Discover devices

```bash
arpfolio
# or choose an interface explicitly
arpfolio scan --interface wlan0
```

The scan displays discovered IP addresses, MAC addresses, manufacturers, and SSH-port status. Note the MAC address of the device you want to save.

### 2. Register a device

```bash
arpfolio remember aa:bb:cc:dd:ee:ff lab-board --user admin --port 22
```

Replace the example MAC address, device name, username, and port with your own values.

### 3. Connect

```bash
arpfolio connect lab-board
```

ARPfolio performs a fresh scan, finds the registered MAC address, checks the saved SSH port, and connects to the IP address observed in that scan.

### 4. Save more than one SSH account

```bash
arpfolio remember aa:bb:cc:dd:ee:ff lab-board --user root --port 22
arpfolio remember aa:bb:cc:dd:ee:ff lab-board --user developer --port 2222
```

Choose the default account:

```bash
arpfolio set-default lab-board admin
```

Or select an account for one connection:

```bash
arpfolio connect root@lab-board
# equivalent form
arpfolio connect lab-board --user developer
```

If multiple accounts are saved and no default is selected, ARPfolio asks you to choose one in an interactive terminal.

## Other commands

| Command | Description |
|---|---|
| `arpfolio list` | List saved devices, interfaces, and SSH accounts. |
| `arpfolio info DEVICE` | Show a device's registered interfaces and SSH accounts. |
| `arpfolio set-default DEVICE USER` | Select the default SSH account. |
| `arpfolio forget MAC` | Remove one registered network interface. |
| `arpfolio forget-device DEVICE` | Remove a device and all its interfaces and accounts. |
| `arpfolio --help` | Show all commands and options. |
| `arpfolio --version` | Show the installed version. |

To use a specific network interface when connecting:

```bash
arpfolio connect lab-board --interface wlan0
```

## Data storage

ARPfolio stores its registry under `~/.local/share/arpfolio/` by default:

- `devices.tsv` stores MAC addresses, device names, and last-known IP information.
- `accounts.tsv` stores SSH usernames, ports, and default-account selections.

The registry files are created with owner-only permissions. No SSH passwords or private keys are stored. Existing v9.0 device registries are retained, and their saved SSH account details are imported automatically when v9.1 first runs.

## Important behavior and safety

- A MAC address identifies a **network interface**, not necessarily an entire physical device. A board with Ethernet and Wi-Fi may have two MAC addresses.
- `SSH OPEN` means the TCP port accepted a connection attempt. It does not confirm that SSH authentication will succeed.
- If a device is not discovered, ARPfolio shows its last-known IP but **does not attempt to connect to that old address**.
- If an IP address is reported with conflicting MAC mappings, ARPfolio treats it as ambiguous and blocks the corresponding SSH connection.
- Normal OpenSSH host-key verification remains enabled. Review host-key warnings instead of bypassing them automatically.
- Only scan networks and devices you own or are authorized to administer.

## Uninstall

Remove the installed command:

```bash
rm -f "$HOME/.local/bin/arpfolio"
```

This keeps your saved device registry. To remove the registry and all saved device/account information too:

```bash
rm -rf "$HOME/.local/share/arpfolio"
```

Only run the second command if you no longer need that data. If you installed ARPfolio in a custom directory, remove the executable from that location instead.

## Contributing

Issues and pull requests are welcome. When reporting a problem, include your Linux distribution, Bash version, ARPfolio version, the command you ran, and the relevant error output. Remove private IP addresses, MAC addresses, usernames, and other sensitive details before posting logs publicly.
