{ modulesPath, ... }:
{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];
  boot.loader = {
    efi.efiSysMountPoint = "/boot/efi";
    grub = {
      efiSupport = true;
      efiInstallAsRemovable = true;
      device = "nodev";
    };
  };
  fileSystems."/boot/efi" = {
    device = "/dev/disk/by-uuid/DC52-78C1";
    fsType = "vfat";
  };
  boot.initrd.availableKernelModules = [
    "ata_piix"
    "uhci_hcd"
    "xen_blkfront"
    "vmw_pvscsi"
  ];
  boot.initrd.kernelModules = [ "nvme" ];
  boot.kernelParams = [ "console=ttyS0,115200" ];
  fileSystems."/" = {
    device = "/dev/disk/by-uuid/5fc0d21b-ddb0-4365-a25e-bb561fc60c19";
    fsType = "ext4";
  };
  fileSystems."/mnt" = {
    device = "/dev/disk/by-uuid/9aceb4d9-3c5f-4086-a66e-c6fca286d599";
    fsType = "btrfs";
    options = [
      "compress=zstd"
      "noatime"
      "nofail"
      "x-systemd.device-timeout=10s"
    ];
  };

  swapDevices = [
    {
      device = "/swap";
      size = 5120;
    }
  ];

  boot.tmp.cleanOnBoot = true;
  zramSwap.enable = true;
}
