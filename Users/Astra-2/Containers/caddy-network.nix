{
  programs.quadlets.quadlets."caddy.network" = {
    Network = {
      NetworkName = "caddy";
      Driver = "bridge";
      Gateway = [
        "10.89.0.1"
        "fdd6:61c:2978:8345::1"
      ];
      IPv6 = true;
      Subnet = [
        "10.89.0.0/24"
        "fdd6:61c:2978:8345::/64"
      ];
    };
  };
}
