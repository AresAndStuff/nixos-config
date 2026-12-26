# claude-box: Alpine VM for Claude Code

A small Alpine Linux VM with Nix, where Claude Code runs in a `nix-shell`.
It has no shared folders, so it can't see or change anything on the desktop.
VM support itself comes from `modules/nixos/vms.nix`.

## 1. Create the VM (once)

1. After the first rebuild with `vms.nix`, start libvirt's network once:
   `sudo virsh net-autostart default && sudo virsh net-start default`
2. Download the **Virtual** x86_64 ISO from <https://alpinelinux.org/downloads/>.
3. In virt-manager: *File → New Virtual Machine → Local install media*, pick
   the ISO, OS "Alpine Linux". 4096 MB RAM, 4 CPUs, 30 GB disk, name
   `claude-box`. Before finishing, don't add any shared folder (filesystem).
4. Boot it, log in as `root` (no password) and run `setup-alpine`:
   - disk: the 30 GB disk, mode **sys**
   - create a user when asked
   - enable the **community** repository
   - SSH server: **openssh**
5. Reboot and remove the ISO (virt-manager: *Show virtual hardware details →
   SATA CDROM → disconnect*).

## 2. Copy these files in and set up Nix

The console window has no copy/paste, so use SSH from a normal terminal.
In the VM: `ip -4 addr show eth0` shows its address (192.168.122.x).

On the desktop:

    scp -r ~/nixos-config/vm/claude-box <user>@192.168.122.x:

In the VM, as root:

    sh /home/<user>/claude-box/setup.sh <user>

Log out, log back in as the user.

## 3. Use it

    ssh <user>@192.168.122.x
    cd ~/claude-box && nix-shell     # first time: downloads Claude Code
    mkdir -p ~/projects && cd ~/projects && git clone <repo> && cd <repo>
    claude

Claude Code shows a link to log in; open it in the desktop's browser.

## What the VM can and can't reach

- Can't: your files. Nothing is mounted; only what you copy in is there.
- Can: the internet (needed for Claude Code and Nix), and other machines on
  your network through NAT, like any device on your LAN. The desktop's own
  firewall still applies to it.
- Snapshot before experiments: virt-manager → *Snapshots* → +.
