# ARPfolio

ARPfolio is a Linux command-line tool for discovering devices on your local network and connecting to registered headless devices over SSH. It identifies saved network interfaces by MAC address instead of relying on DHCP-assigned IP addresses, so it can rediscover a device after its IP address changes.

It is designed for people who regularly work with development boards, single-board computers, servers, and other headless Linux systems.

## Features

- **Local network discovery:** discovers IPv4 devices on the local Layer-2 network using `arp-scan`.
- **SSH port checks:** uses Nmap to check the configured SSH ports of discovered devices.
- **MAC-based device recognition:** associates a friendly device name with a network interface's MAC address, rather than treating its current IP address as its identity.
- **Multiple SSH accounts:** save more than one SSH username and port for a named device.
- **Default SSH account:** choose which saved account `connect DEVICE_NAME` should use.
- **Current-IP SSH connection:** performs a fresh discovery before connecting, then uses the IP address observed in that scan.
- **IP-change reporting:** reports when a registered MAC address is discovered at a different IP address.
- **Connection safety checks:** detects ambiguous IP/MAC mappings and does not offer an SSH connection for those mappings.
- **Offline-device reporting:** shows the last known IP and last-seen time for registered interfaces that were not discovered. It does not try to connect to an offline device using that old IP address.
- **Device and account management:** list, inspect, register, and remove saved devices and SSH accounts.
- **No stored credentials:** ARPfolio does not store SSH passwords or private keys.

## How it works

1. ARPfolio detects the selected network interface and its IPv4 network.
2. It runs `arp-scan` to discover devices that respond on the local Layer-2 network.
3. It uses Nmap to check the configured SSH TCP ports on the discovered IP addresses.
4. It matches discovered MAC addresses against your saved device registry.
5. When you run `arpfolio connect DEVICE_NAME`, it performs a fresh discovery and connects to the current IP address associated with the registered MAC address.

ARP discovery is limited to the local Layer-2 broadcast domain, typically the current LAN or VLAN. It does not discover devices across routers or separate VLANs.

## Requirements and dependencies

### Runtime requirements

- **Linux**
- **Bash 4.3 or newer**
- **iproute2**, which provides the `ip` command
- **arp-scan**, for local network discovery
- **Nmap**, for SSH port checks
- **util-linux**, which provides `flock` for registry locking
- **OpenSSH client**, which provides `ssh` and is needed for the `connect` command
- Standard command-line utilities, including `awk`, `sort`, `date`, `mkdir`, `mktemp`, `chmod`, `mv`, `rm`, `cat`, and `sed`
- **sudo**, when running ARPfolio as a normal user, so it can run `arp-scan` with the required privileges

The OpenSSH **client** is needed on the computer running ARPfolio. The target device must separately have an SSH server enabled and an account that you are allowed to access.

The installer checks that Bash is available and validates the script syntax. It does **not** install the runtime dependencies. ARPfolio checks the commands needed for the operation you run and prints a package-install hint if dependencies are missing.

### Install dependencies by distribution

Use the command for your distribution family. Package names can vary slightly between releases and derivatives.

**Debian / Ubuntu / Linux Mint and other APT-based distributions**

```bash
sudo apt update
sudo apt install bash iproute2 arp-scan nmap openssh-client sudo util-linux gawk coreutils sed
```

**Fedora / RHEL / CentOS and other DNF-based distributions**

```bash
sudo dnf install bash iproute arp-scan nmap openssh-clients sudo util-linux gawk coreutils sed
```

**Arch Linux / Manjaro and other Pacman-based distributions**

```bash
sudo pacman -S --needed bash iproute2 arp-scan nmap openssh sudo util-linux gawk coreutils sed
```

**openSUSE and other Zypper-based distributions**

```bash
sudo zypper install bash iproute2 arp-scan nmap openssh-clients sudo util-linux gawk coreutils sed
```

**Alpine Linux and other APK-based environments**

```bash
sudo apk add bash iproute2 arp-scan nmap openssh-client-default sudo flock gawk coreutils sed
```

On openSUSE, `arp-scan` may be supplied through PackageHub, depending on the release and repositories enabled. On Alpine, make sure the `community` repository is enabled for `arp-scan`; Alpine packages the SSH client as `openssh-client-default` and provides `flock` as its own package. On minimal installations, check that the standard utilities listed above are present too. If your distribution uses different package names, install the packages that provide the required commands. You can also run the relevant ARPfolio command to see its missing-dependency hint.

## Installation

### 1. Get the source

Clone the repository (replace `YOUR_GITHUB_USERNAME` with your GitHub username or organization):

```bash
git clone https://github.com/YOUR_GITHUB_USERNAME/ARPFolio.git
cd ARPFolio
```

You can also download the repository ZIP from GitHub and extract it.

### 2. Check the file names

The installer expects the executable to be named exactly `arpfolio` and to be in the same directory as `install.sh`:

```text
ARPFolio/
├── arpfolio
└── install.sh
```

If you have renamed the executable to `arpfolio.sh`, rename it before installing:

```bash
mv arpfolio.sh arpfolio
```

### 3. Make the files executable and install

```bash
chmod +x arpfolio install.sh
./install.sh
```

By default, the installer copies `arpfolio` to:

```text
~/.local/bin/arpfolio
```

Run the installer as your normal user. Do not use `sudo` for the default user-level installation.

To replace an existing installation:

```bash
./install.sh --force
```

To install to a different directory:

```bash
./install.sh --bindir "$HOME/bin"
```

For an intentional system-wide installation:

```bash
sudo ./install.sh --bindir /usr/local/bin
```

The installer does not alter your device registry or install the runtime dependencies.

### 4. Check the installation

```bash
arpfolio --version
arpfolio --help
```

The default installation directory `~/.local/bin` must be in your `PATH`. The installer tells you if it is not and prints a suitable command for your shell. For Bash, for example, you can add this to `~/.bashrc`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Then reload the shell configuration:

```bash
source ~/.bashrc
```

## Usage

Run `arpfolio` or `arpfolio scan` to discover devices on the default network interface:

```bash
arpfolio
# or
arpfolio scan
```

To choose a network interface explicitly:

```bash
arpfolio scan --interface wlo1
```

To set the default SSH port used when checking unregistered devices:

```bash
arpfolio scan --port 2222
```

To disable colored output:

```bash
arpfolio scan --no-color
```

### Register a device

First, discover the device and note its MAC address. Then register that MAC address with a memorable device name and SSH account:

```bash
arpfolio remember 02:00:00:00:00:01 radxa-q6a --user radxa --port 22
```

Replace the example MAC address, device name, username, and port with the values for your device.

If `--user` is omitted, ARPfolio uses the `SSH_USER` environment variable, or `root` if it is not set. If `--port` is omitted, it uses `SSH_PORT`, or `22` by default.

### Save multiple SSH accounts

You can associate multiple SSH accounts with the same device name. Run `remember` again with another username:

```bash
arpfolio remember 02:00:00:00:00:01 radxa-q6a --user root --port 22
arpfolio remember 02:00:00:00:00:01 radxa-q6a --user developer --port 2222
```

Accounts are associated with the device name, not with a single MAC address. This also allows multiple network interfaces to be registered under the same device name.

Choose the default account:

```bash
arpfolio set-default radxa-q6a radxa
```

If a device has multiple saved accounts and no default is selected, `arpfolio connect radxa-q6a` asks you to choose an account in an interactive terminal. You can avoid the prompt by specifying the account explicitly.

### Connect to a device

Use the selected default account, or the only saved account:

```bash
arpfolio connect radxa-q6a
```

Specify a particular saved user with `USER@DEVICE_NAME`:

```bash
arpfolio connect root@radxa-q6a
```

The equivalent `--user` form is also supported:

```bash
arpfolio connect radxa-q6a --user developer
```

Choose the interface used for discovery:

```bash
arpfolio connect radxa-q6a --interface wlo1
```

Before starting SSH, ARPfolio displays the device name, MAC address, freshly discovered IP address, username, port, and SSH port status.

### View saved devices and accounts

List registered network interfaces and saved SSH accounts:

```bash
arpfolio list
```

Show the interfaces and SSH accounts belonging to one named device:

```bash
arpfolio info radxa-q6a
```

`list` and `info` display saved information. They do not perform a live network scan. The IP shown there is the last-known IP, not a guarantee that the device is currently online.

### Remove saved entries

Remove one registered network interface by MAC address:

```bash
arpfolio forget 02:00:00:00:00:01
```

If that was the last interface registered under the device name, its SSH account profiles are removed too. If other interfaces remain under the same device name, their account profiles are retained.

Remove a named device, all its registered interfaces, and all its SSH accounts:

```bash
arpfolio forget-device radxa-q6a
```

### Command reference

| Command | Purpose |
|---|---|
| `arpfolio` or `arpfolio scan` | Discover local devices and check configured SSH ports. |
| `arpfolio remember MAC DEVICE [--user USER] [--port PORT]` | Register or update a network interface and save an SSH account. |
| `arpfolio list` | List saved interfaces and SSH accounts. |
| `arpfolio info DEVICE` | Show the interfaces and SSH accounts for a device. |
| `arpfolio set-default DEVICE USER` | Set the default SSH account for a device. |
| `arpfolio connect DEVICE` | Rediscover a device and connect using its default or only account. |
| `arpfolio connect USER@DEVICE` | Rediscover a device and connect using a specified saved account. |
| `arpfolio forget MAC` | Remove one registered network interface. |
| `arpfolio forget-device DEVICE` | Remove a device and all its registered interfaces and accounts. |
| `arpfolio --help` | Display built-in help. |
| `arpfolio --version` | Display the ARPfolio version. |

## Configuration

The following environment variables are supported:

| Variable | Purpose | Default |
|---|---|---|
| `ARPFOLIO_DATA_DIR` | Override the directory used for saved data. | `~/.local/share/arpfolio` |
| `XDG_DATA_HOME` | Set the XDG data directory used when `ARPFOLIO_DATA_DIR` is not set. | `~/.local/share` |
| `IFACE` | Set the default network interface for discovery. | Interface used by the default IPv4 route |
| `SSH_USER` | Default username used by `remember` when `--user` is omitted. | `root` |
| `SSH_PORT` | Default SSH port used by `remember` when `--port` is omitted and for unregistered devices during scans. | `22` |
| `NO_COLOR` | Disable colored output when set to a non-empty value. | Unset |

Example:

```bash
IFACE=wlo1 arpfolio scan
```

## Data storage and v9.0 migration

By default, ARPfolio stores its data in:

```text
~/.local/share/arpfolio/
├── devices.tsv
├── accounts.tsv
└── .registry.lock
```

- `devices.tsv` stores network-interface identity and last-known information, including MAC address, device name, last IP, and last-seen time.
- `accounts.tsv` stores the SSH usernames, ports, and default-account selection for each named device.
- `.registry.lock` coordinates registry updates when multiple ARPfolio processes run at the same time.

The data directory is restricted to the current user, and registry files are created with owner-only permissions. ARPfolio does not save passwords or private keys.

When v9.1 is run for the first time with an existing v9.0 registry, it automatically imports the old SSH account information into `accounts.tsv`. The existing device registry is retained.

To use a different data directory, set `ARPFOLIO_DATA_DIR` before running ARPfolio. Back up this directory if you want to preserve your device registrations when moving to another computer.

## Safety and behavior notes

- Use ARPfolio only on networks and devices that you own or are authorized to administer.
- ARP scanning requires elevated privileges. When ARPfolio is run as a normal user, it invokes `sudo` for `arp-scan`.
- An `SSH OPEN` result means the TCP port accepted a connection attempt. It does **not** prove that the username, password, or SSH key will authenticate successfully.
- A MAC address identifies a network interface, not necessarily an entire physical device. A board with both Ethernet and Wi-Fi may have two different MAC addresses.
- DHCP address changes are handled by discovering the current IP for a registered MAC address before connecting.
- If the device is not discovered, ARPfolio reports its last-known address but does not attempt to connect to that stale address.
- If the scan reports an ambiguous IP-to-MAC mapping, ARPfolio blocks the corresponding SSH connection rather than guessing which device owns the address.
- ARPfolio leaves normal OpenSSH host-key verification enabled. Review host-key warnings carefully, especially after a device has been reconfigured or reinstalled.

## Uninstall

Remove the installed command:

```bash
rm -f "$HOME/.local/bin/arpfolio"
```

This does not remove the saved device registry. To delete the registry and all saved device/account information as well:

```bash
rm -rf "$HOME/.local/share/arpfolio"
```

Only run the second command if you are sure you no longer need the saved data. If you installed ARPfolio in a custom or system-wide directory, remove the executable from that installation directory instead.

## Troubleshooting

**`arpfolio: command not found`**

Check that `~/.local/bin` is in your `PATH`, then reload your shell configuration or run the executable by its full path.

**The installer says it cannot find `arpfolio` beside `install.sh`.**

The executable must be named exactly `arpfolio`, without a `.sh` suffix, and both files must be in the same directory. Rename it with `mv arpfolio.sh arpfolio` if necessary.

**ARP discovery fails or returns no devices.**

Check that you selected the correct interface, that it has an IPv4 address, that you are on the same LAN/VLAN as the target, and that `arp-scan` and `sudo` are installed. Some wireless networks or access points isolate clients from one another.

**The scan says SSH is closed, filtered, or unknown.**

Check that the target device is online, its SSH server is running, the configured port is correct, and the network firewall permits the connection. A port scan result is not an authentication test.

**SSH reports a host-key warning.**

Do not bypass the warning automatically. Verify the target device's identity and host key before changing or removing any entry in your local `known_hosts` file.

## Contributing

Bug reports, ideas, and pull requests are welcome. Please include your Linux distribution, Bash version, ARPfolio version, the command you ran, and relevant error output when reporting a problem. Remove private IPs, MAC addresses, usernames, and other sensitive details from logs before posting them publicly.
