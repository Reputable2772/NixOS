/**
  All the config goes here. System config, per-user config, overall flake config, etc.
  The aim is to replace the old config modules.

  If you don't want something, or want to disable the module, set the value to null.

  All the keys are added to ssh-agent using KeePassXC.
*/
{
  _home ? { },
}:
rec {
  system = {
    timezone = "Asia/Kolkata";
    locale = "en_IN";
    lenovo-laptop = {
      secrets = {
        /**
          The SSH Keys for encrypting system related secrets.
          This key should not have password, since age(nix) doesn't support using ssh-agent.
          If you do set a password, it should be entered everytime the system is booted up,
          or everytime you switch configurations.

          Note: If you set a password for this, you most probably cannot use any
          deployment tools like cachix-deploy, colmena, etc.
        */
        encryption = {
          # /persist because of impermanence nix-community/impermanence#301
          pkeyfile = "/persist/etc/ssh/Lenovo-Encryption";
          key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN618WSaf14crbHvqgDdhAqkgjz6tmyjKwL00viq5CQd";
        };
      };

      mounts = {
        # Need to have a corresponding age file with the object name, if you want to provide authentication.
        # bitlocker = {
        #   windows = {
        #     source = "/dev/nvme0n1p4";
        #     mountpoint = "/mnt/Windows";
        #     authentication = true;
        #     fsType = "ntfs";
        #     nofail = true;
        #   };
        # };
      };
    };

    hp-laptop = {
      secrets = {
        encryption = {
          pkeyfile = "/etc/ssh/HP-Encryption";
          key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIO9rLYwb+3DofPSPGlif3FvrIb2V/ujfn3u7d/YmfU7s";
        };
      };
    };

    astra-1 = {
      secrets = {
        encryption = {
          pkeyfile = "/etc/ssh/Astra-1";
          key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDPuAW9dlf0Q/siS8iCyfLqgBnc/dRF+FXYOjDFLkVJlsXFRSUNN44oYFGDG9KeMBd1T2U/OZ4APGVFGASP0rQuQyp6FL3M7HIl2hTH9ABvjUKd02gy94OysGn/wh5WGaroCJWHQR2nGD+VaoYA6vq8DbgHUEmJaP1V165Xxc2lOrlQ+0or7BmfXY6VmQxFPMj0bfYAly/PFopvz463RG5bV2e/H4WrhkjHP+hrposb+IwGV6JuFLE9U0njSwbADlLJb+Vuv1o1Tn4TNxRDBI/vrbw4k2676nOFXR+I03YQWHAKcHgn6w0vzQAX43r7L4f/jaPY+fBIakf8rH49Mnmwrkif8vL9cci9Jz6HHlJq99lJSQLQuObJlGD4FzIKtgsuQViZh3QyIt9Dr5Q4ksE+I0fT8GPqbUQb7M96t4mKex98//gdS6KIhbAvQwXcbKiTK/ap4uHR+mB24dHVoJndLpxAOaHZ0Ovrrwb0DJXTQ561KQEM2HmKe95PIvMCZzM=";
        };
      };
    };

    rescue = { };
  };

  users = rec {
    wickedwizard = rec {
      home = _home.wickedwizard or "";
      wallpaper = ./wallpaper.jpg;
      /**
        Set secretspec secret with name
        USER_BACKUP.
      */
      backup = rec {
        # Internal variables
        base = "${home}/Documents";

        repository = "${home}/Backup";
        paths = {
          include = [ base ];
          exclude = [ ];
        };
        # Ludusavi is a backup tool for Games.
        ludusavi = import ./ludusavi.nix {
          inherit home;
          games = "${base}/Games";
        };
      };

      # Drives or gocryptfs locations to mount.
      mounts = {
        /**
          By default, authentication for these gocryptfs folders is assumed to be false.
          If authentication is necessary, set `authentication = true`.

          A corresponding secret is added to secretspec automatically.
          Just `nix build` secretspec config file, and set the secret with
          the same name as the attrset name for each mount.
        */
        gocryptfs = {
          important_files = {
            source = "${dir.base}/Important-Files";
            mountpoint = "${dir.base}/../Mounted/Important-Files";
            authentication = true;
          };
        };
      };
      dir = rec {
        # Internal variable, should not be used
        base = "${home}/Documents";
        books = "${home}/Books";
        # Where to store the browser profiles, for easily moving it about.
        browsers = "${base}/Browsers";
        # Where to store all container data. Set to null to disable containers.
        containers = "${home}/Containers";
        # Where Obsidian Notes are stored.
        notes = "${base}/Notes";
        # Where MindWTR is stored.
        mindwtr = "${base}/MindWTR";
      };
      git = {
        # The username and email to set for Git.
        username = "Reputable2772";
        email = "153411261+Reputable2772@users.noreply.github.com";
        secrets = {
          inherit (secrets) authentication signing;
        };
      };
      secrets = {
        # Passwords should not be set for this key, look above.
        # Every user & host should have an encryption key set, if they
        # want secretspec encryption
        encryption = {
          pkeyfile = "${home}/.ssh/wickedwizard";
          key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILsy1bfWG4U17PEZAc4KKVFDxIRtC4fyA8lPCG/f8/ZK";
        };
        # The SSH Key that is used for authentication by Git
        authentication = {
          pkeyfile = "${home}/.ssh/git-authentication";
          key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOkJ2Ocy3vhx4jWQlYv0kTPNp6YwiYOlLGxOmXjcAoOd";
        };
        # The SSH Key that is used for signing by Git
        signing = {
          pkeyfile = "${home}/.ssh/git-signing";
          key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB7s075auCly0MMeG91zc20jjzzp4vm0cz0V8SBGNNpR";
        };
      };
      containers = rec {
        # Not a container, refer to Users/WickedWizard/Programs/Selfhosted/backup.nix.
        # Can contain the path with docker mount path, or without. Doesn't matter.
        backup = {
          blacklistedContainers = [
            "ollama.container"
          ];
          blacklistedPaths = [
            # lidarr.custom.downloadPath
            # lidarr.custom.music.libraryPath
            "/var/log/journal"
          ]
          ++ syncthing.custom.folders;
          location = "${dir.base}/Applications/Containers-Backup";
        };
        caddy = {
          # Setting it to null or omitting it will use the default directory
          # # inherited from dir.containers above
          dir = null;
          # Environment variables
          env = [ ];
        };
        # baikal = {
        #   dir = null;
        #   env = null;
        # };
        vaultwarden = {
          dir = null;
          env = [
            "WEBSOCKET_ENABLE=true"
            "ROCKET_PORT=80"
            "PUSH_ENABLED=true"
            "LOG_FILE=/data/vaultwarden.log"
            "EXPERIMENTAL_CLIENT_FEATURE_FLAGS=ssh-key-vault-item,ssh-agent-v2,pm-26340-linux-biometrics-v2,simple-login-self-host-alias"
          ];
        };
        syncthing = {
          dir = null;
          env = [
            "TZ=${system.timezone}"
            "PUID=0"
            "PGID=0"
          ];
          # All custom config that a container requires is put here.
          # Applicable on a per-container basis only.
          custom = {
            # Internal and external mapping of folders for Syncthing
            folders =
              map (x: dir.base + "/" + x) [
                "Android/Backups:/android-backups"
                "Android/Tasker:/android-tasker"
                "Important-Files:/important-files"
                # "Joplin:/joplin"
                "Study-Materials:/study-materials"
                "Notes:/notes"
                "MindWTR:/mindwtr"
              ]
              ++ [
                "${backup.location}:/containers-backup"
                "${wickedwizard.backup.repository}:/backup"
                "${dir.books}:/books"
              ];
          };
        };
        linkding = {
          dir = null;
          env = null;
        };
        ente_museum = {
          dir = "${dir.containers}/Ente/museum";
          env = [ "ENTE_CREDENTIALS_FILE=/credentials.yaml" ];
        };
        ente_postgres = {
          dir = "${dir.containers}/Ente/postgres";
          env = null;
        };
        # ente_socat = {
        #   dir = "${dir.containers}/Ente/socat";
        #   env = null;
        # };
        # ente_minio = {
        #   dir = "${dir.containers}/Ente/minio";
        #   env = null;
        # };
        # ente_minio-provision = {
        #   dir = "${dir.containers}/Ente/minio-provision";
        #   env = null;
        # };
        wud = {
          dir = null;
          env = [ "TZ=${system.timezone}" ];
        };
        ollama = {
          dir = null;
          env = [
            # "OLLAMA_VULKAN=1"
            "OLLAMA_NUM_GPU=0"
            "OLLAMA_INTEL_GPU=false"
            "OLLAMA_KEEP_ALIVE=10m"
            "OLLAMA_LOAD_TIMEOUT=15m"
          ];
        };
        podman-socket-proxy = {
          dir = null;
          env = null;
        };
        radicale = {
          dir = null;
          env = [ "TZ=${system.timezone}" ];
        };
        crowdsec = {
          dir = null;
          env = null;
        };
        kavita = {
          dir = null;
          env = null;
          custom.booksDir = dir.books;
        };
        # Check Notes.md
        wireguard = {
          dir = null;
          env = null;

          network = {
            domain = "lenovo";
            ipv4 = {
              subnet = "10.20.0.0/24";
              gateway = "10.20.0.1";
              ip = "10.20.0.2";
            };
            ipv6 = {
              subnet = "fd00:20::/64";
              gateway = "fd00:20::1";
              ip = "fd00:20::2";
            };
          };

          # Reference to the central WireGuard server node
          server = astra-1.containers.wireguard;
        };
      };
    };
    guest = { };
    maintenance = rec {
      home = _home.maintenance or "";
      secrets = rec {
        encryption = {
          key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAQpS9zfSJ6IWbXOs4ndPMJp93yQVfYahKfsUbRosFbC";
          pkeyfile = "${home}/.ssh/maintenance";
        };
        ssh = encryption;
      };
      dir.containers = "${home}/Containers";
      containers = {
        minecraft = {
          dir = null;
          env = [
            "EULA=TRUE"
            "TYPE=FABRIC"
            "MEMORY=5G"
            "TZ=Asia/Kolkata"
            "ONLINE_MODE=FALSE"
            "ENFORCE_SECURE_PROFILE=FALSE"
            "VERSION_FROM_MODRINTH_PROJECTS=FALSE"
            "VERSION=26.1"
            # fabrictailor,easyauth,ledge have not been released for 26.1
            "MODRINTH_PROJECTS=fabric-api,fabric-language-kotlin,lithium,ferrite-core"
            "OPS=wickedwizard3588"
          ];
        };
        # Check Notes.md
        wireguard = {
          dir = null;
          env = null;

          network = {
            domain = "hp";
            ipv4 = {
              subnet = "10.30.0.0/24";
              gateway = "10.30.0.1";
              ip = "10.30.0.2";
            };
            ipv6 = {
              subnet = "fd00:30::/64";
              gateway = "fd00:30::1";
              ip = "fd00:30::2";
            };
          };

          # Reference to the central WireGuard server node
          server = astra-1.containers.wireguard;
        };
      };
    };
    astra-1 = rec {
      home = _home.astra-1 or "";
      secrets = rec {
        encryption = {
          key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGj9+cqVLVe9jElkvjx0UZ16HXVzdr7VE80pFtwzvJac";
          pkeyfile = "${home}/.ssh/astra-1";
        };
        ssh = encryption;
      };
      dir.containers = "/mnt/selfhosted/Containers";
      containers = {
        ollama = {
          dir = null;
          env = [
            "GGML_VULKAN=1"
            "OLLAMA_KEEP_ALIVE=10m"
            "OLLAMA_IGPU_ENABLE=1"
            "OLLAMA_LOAD_TIMEOUT=15m"
          ];
        };
        freellmapi = {
          dir = null;
          env = [
            "NODE_ENV=production"
            "PORT=3001"
            "FALLBACK_TIME_BUDGET_MS=0"
          ];
        };
        caddy = {
          dir = null;
          env = null;
        };
        duckai = {
          dir = null;
          env = null;
        };
        shared-context-mcp = {
          dir = null;
          env = null;
        };
        crowdsec = {
          dir = null;
          env = null;
        };
        kavita = {
          dir = null;
          env = [
            "PUID=0"
            "PGID=0"
            "TZ=${system.timezone}"
          ];
        };
        n8n = {
          dir = null;
          env = [
            "N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS=true"
            "N8N_PROTOCOL=https"
            "NODE_ENV=production"
            "GENERIC_TIMEZONE=${system.timezone}"
            "TZ=${system.timezone}"
            "N8N_RESTRICT_FILE_ACCESS_TO=/files/"
            # Since I'm using reverse proxy setup with N8N_HOST env var.
            "N8N_PROXY_HOPS=1"
          ];
          custom.volumeMounts = [
            "${dir.containers}/N8N-Custom:/files"
          ];
        };
        n8n-runners = {
          dir = null;
          env = null;
        };
        # Check notes.md
        wireguard = {
          dir = null;
          env = null;

          isServer = true;
          listen = {
            port = 51820;
            externalPort = 51235;
            endpoint = "astra-1.@BASE_DOMAIN@:51235";
          };

          network = {
            domain = "astra";
            ipv4 = {
              subnet = "10.10.0.0/24";
              gateway = "10.10.0.1";
              ip = "10.10.0.2";
            };
            ipv6 = {
              subnet = "fd00:10::/64";
              gateway = "fd00:10::1";
              ip = "fd00:10::2";
            };
          };

          dns = {
            ip = "10.10.0.53";
            ipv6 = "fd00:10::53";
          };

          # Reference to all peers that connect here.
          peers = {
            wickedwizard = wickedwizard.containers.wireguard;
            # maintenance = maintenance.containers.wireguard;
          };
        };
      };
    };
    remotebuild = {
      secrets = {
        inherit (astra-1.secrets) ssh;
      };
    };
  };

  /**
    Secrets are entirely handled by secretspec.
    Agenix is purely used for easier viewing
    and bulk changes of secrets to the age file
    manually.
  */
  "wickedwizard.age" = {
    publicKeys = [ users.wickedwizard.secrets.encryption.key ];
    armor = true;
  };
  "maintenance.age" = {
    publicKeys = [ users.maintenance.secrets.encryption.key ];
    armor = true;
  };
  "user-astra-1.age" = {
    publicKeys = [ users.astra-1.secrets.encryption.key ];
    armor = true;
  };
  "lenovo-laptop.age" = {
    publicKeys = [ system.lenovo-laptop.secrets.encryption.key ];
    armor = true;
  };
  "hp-laptop.age" = {
    publicKeys = [ system.hp-laptop.secrets.encryption.key ];
    armor = true;
  };
  "astra-1.age" = {
    publicKeys = [ system.astra-1.secrets.encryption.key ];
    armor = true;
  };
}
