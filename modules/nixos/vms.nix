{ lib, ... }:

# Virtual machines: QEMU/KVM through libvirt, managed in virt-manager.
#
# The Alpine VM for Claude Code ("claude-box") is set up by hand once, see
# vm/claude-box/README.md. It gets no shared folders, so nothing from this machine is
# visible inside it; files only go in when copied in (scp/git).
#
# Once after the first rebuild, start libvirt's NAT network and keep it on:
#   sudo virsh net-autostart default && sudo virsh net-start default
{
  virtualisation.libvirtd.enable = true; # QEMU/KVM; UEFI firmware included
  programs.virt-manager.enable = true;


  # libvirtd always puts cloud-hypervisor on the PATH of its virtchd service,
  # and 26.05's version is marked insecure (a guest can read host files
  # through a damaged QCOW2 image). The VMs here run on QEMU, so leave it out
  # instead of allowing the insecure package.
  systemd.services.virtchd.path = lib.mkForce [ ];

  # manage VMs without sudo
  users.users.ado.extraGroups = [ "libvirtd" ];

  # virt-manager connects to the system libvirt on start
  home-manager.users.ado.dconf.settings."org/virt-manager/virt-manager/connections" = {
    autoconnect = [ "qemu:///system" ];
    uris = [ "qemu:///system" ];
  };
}
