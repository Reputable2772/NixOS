{
  config,
  lib,
  ...
}:
{
  services.power-profiles-daemon.enable = lib.mkForce (!config.programs.hyprland.enable);
  powerManagement.powertop.enable = true;
  services.tlp.enable = config.programs.hyprland.enable;

  services.tlp.settings = {
    # General
    TLP_ENABLE = "1";
    TLP_WARN_LEVEL = "3";
    TLP_DEFAULT_MODE = "AC";

    USB_AUTOSUSPEND = "1";
    USB_EXCLUDE_AUDIO = "1";
    USB_EXCLUDE_PRINTER = "0";

    RESTORE_DEVICE_STATE_ON_STARTUP = "1";

    START_CHARGE_THRESH_BAT0 = "75";
    STOP_CHARGE_THRESH_BAT0 = "80";
    RESTORE_THRESHOLDS_ON_BAT = "1";

    # Performance (_ON_AC)
    CPU_DRIVER_OPMODE_ON_AC = "active";
    CPU_SCALING_GOVERNOR_ON_AC = "performance";
    CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
    CPU_MIN_PERF_ON_AC = "0";
    CPU_MAX_PERF_ON_AC = "100";
    CPU_BOOST_ON_AC = "1";
    CPU_HWP_DYN_BOOST_ON_AC = "1";
    PLATFORM_PROFILE_ON_AC = "performance";
    MEM_SLEEP_ON_AC = "deep";
    INTEL_GPU_MIN_FREQ_ON_AC = "100";
    INTEL_GPU_MAX_FREQ_ON_AC = "1300";
    INTEL_GPU_BOOST_FREQ_ON_AC = "1300";
    WIFI_PWR_ON_AC = "off";
    RUNTIME_PM_ON_AC = "on";
    PCIE_ASPM_ON_AC = "performance";

    # Balanced (_ON_BAT)
    CPU_DRIVER_OPMODE_ON_BAT = "active";
    CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
    CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
    CPU_MIN_PERF_ON_BAT = "0";
    CPU_MAX_PERF_ON_BAT = "35";
    CPU_BOOST_ON_BAT = "0";
    CPU_HWP_DYN_BOOST_ON_BAT = "0";
    PLATFORM_PROFILE_ON_BAT = "low-power";
    MEM_SLEEP_ON_BAT = "deep";
    INTEL_GPU_MIN_FREQ_ON_BAT = "100";
    INTEL_GPU_MAX_FREQ_ON_BAT = "450";
    INTEL_GPU_BOOST_FREQ_ON_BAT = "450";
    WIFI_PWR_ON_BAT = "on";
    RUNTIME_PM_ON_BAT = "auto";
    PCIE_ASPM_ON_BAT = "powersupersave";

    # Power-Saver (_ON_SAV)
    CPU_DRIVER_OPMODE_ON_SAV = "passive";
    CPU_SCALING_GOVERNOR_ON_SAV = "powersave";
    CPU_ENERGY_PERF_POLICY_ON_SAV = "power";
    CPU_MIN_PERF_ON_SAV = "0";
    CPU_MAX_PERF_ON_SAV = "1";
    CPU_BOOST_ON_SAV = "0";
    CPU_HWP_DYN_BOOST_ON_SAV = "0";
    PLATFORM_PROFILE_ON_SAV = "low-power";
    INTEL_GPU_MIN_FREQ_ON_SAV = "100";
    INTEL_GPU_MAX_FREQ_ON_SAV = "150";
    INTEL_GPU_BOOST_FREQ_ON_SAV = "150";
    WIFI_PWR_ON_SAV = "on";
    RUNTIME_PM_ON_SAV = "auto";
    PCIE_ASPM_ON_SAV = "powersupersave";
  };

  # services.auto-cpufreq = {
  #   enable = config.programs.hyprland.enable;
  #   settings = {
  #     charger = {
  #       governor = "performance";
  #       turbo = "auto";
  #     };

  #     battery = {
  #       governor = "powersave";
  #       scaling_max_freq = 1460000;
  #       turbo = "never";
  #       enable_thresholds = true;
  #       start_threshold = 20;
  #       stop_threshold = 90;
  #     };
  #   };
  # };
}
