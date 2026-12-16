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
    device = "/dev/disk/by-uuid/6F9B-0E15";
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
    device = "/dev/disk/by-uuid/f7b1b578-d8ee-46b9-bbbf-efb5fc889a09";
    fsType = "ext4";
  };
  fileSystems."/mnt" = {
    device = "/dev/disk/by-uuid/c626621e-571b-4b0f-8df8-ba58a8918b6c";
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
