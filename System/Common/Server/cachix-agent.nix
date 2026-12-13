{ config, ... }: {
  secretspec.config.profiles.${config.networking.hostName}.CACHIX_AGENT_TOKEN.description =
    "Token to connect to Cachix Deploy as an agent";

  services.cachix-agent = {
    enable = true;
    credentialsFile =
      config.secretspec.secrets.profiles.${config.networking.hostName}.CACHIX_AGENT_TOKEN.envPath;
  };
}
