{
  osConfig,
  config,
  lib,
  ...
}:
let
  podman = lib.getExe osConfig.virtualisation.podman.package;
in
{
  secretspec.config = {
    profiles.astra-2 = {
      DB_PASSWORD = {
        description = "MySQL application user password for Campus Resolve Ledger.";
        ref.item = "MYSQL_PASSWORD";
      };
      MYSQL_PASSWORD = {
        description = "MySQL application user password for Campus Resolve Ledger.";
        type = "password";
        generate = true;
      };
      MYSQL_ROOT_PASSWORD = {
        description = "MySQL root password for Campus Resolve Ledger.";
        type = "password";
        generate = true;
      };
      JWT_SECRET = {
        description = "HS256 JWT signing secret (>= 32 chars) for Campus Resolve Ledger.";
        type = "password";
        generate = true;
      };
      CLIENT_URL = {
        description = "Public frontend origin URL for Campus Resolve Ledger CORS.";
        composed = "https://crl.\${HOST_DOMAIN}";
      };
      GROQ_API_KEY = {
        description = "Optional Groq API key for Resolve AI.";
        required = false;
        default = "";
      };
      EMAIL_USER = {
        description = "Optional outbound email username.";
        required = false;
        default = "";
      };
      EMAIL_PASS = {
        description = "Optional outbound email password.";
        type = "password";
        required = false;
        default = "";
      };
      CRL_SMTP_USER = {
        description = "Optional SMTP username for Campus Resolve Ledger outbound email.";
        required = false;
        default = "";
      };
      CRL_SMTP_PASS = {
        description = "Optional SMTP password for Campus Resolve Ledger outbound email.";
        type = "password";
        required = false;
        default = "";
      };
      RESEND_API_KEY = {
        description = "Optional Resend API key for outbound email.";
        required = false;
        default = "";
      };
    };

    scopes.crl-mysql.secrets = [
      "MYSQL_PASSWORD"
      "MYSQL_ROOT_PASSWORD"
    ];

    scopes.crl-backend.secrets = [
      "DB_PASSWORD"
      "JWT_SECRET"
      "CLIENT_URL"
      "GROQ_API_KEY"
      "EMAIL_USER"
      "EMAIL_PASS"
      "RESEND_API_KEY"
    ];
  };

  xdg.configFile."crl/smtp.env".text = ''
    SMTP_USER=@CRL_SMTP_USER@
    SMTP_PASS=@CRL_SMTP_PASS@
  '';

  secretspec.runtimeSecretReplacements."${config.xdg.configHome}/crl/smtp.env" = {
    "@CRL_SMTP_USER@" = config.secretspec.secrets.profiles.astra-2.CRL_SMTP_USER.plainPath;
    "@CRL_SMTP_PASS@" = config.secretspec.secrets.profiles.astra-2.CRL_SMTP_PASS.plainPath;
  };

  containers.caddy.services.crl = "crl-frontend:8080";

  programs.quadlets.quadlets = {
    "crl.network".Network = {
      NetworkName = "crl";
      Driver = "bridge";
    };

    "crl-mysql.volume".Volume.VolumeName = "crl-mysql";
    "crl-uploads.volume".Volume.VolumeName = "crl-uploads";

    "crl-mysql.container" = {
      Container = {
        ContainerName = "crl-mysql";
        Image = "docker.io/library/mysql:8.0";
        Pull = "always";
        Network = "crl.network";
        NetworkAlias = [ "mysql" ];
        EnvironmentFile = config.secretspec.secrets.scopes.crl-mysql.path;
        Environment = [
          "MYSQL_DATABASE=campus_resolve_ledger_prod"
          "MYSQL_USER=crl_app"
        ];
        Exec = [
          "--character-set-server=utf8mb4"
          "--collation-server=utf8mb4_unicode_ci"
          "--default-authentication-plugin=mysql_native_password"
        ];
        Volume = [
          "crl-mysql.volume:/var/lib/mysql"
        ];
        HealthCmd = ''mysqladmin ping -h 127.0.0.1 -uroot -p"$MYSQL_ROOT_PASSWORD" --silent'';
        HealthInterval = "10s";
        HealthTimeout = "5s";
        HealthRetries = 10;
        HealthStartPeriod = "30s";
      };

      Service.Restart = "always";
    };

    "crl-backend.container" = {
      Unit = {
        After = [ "crl-mysql.service" ];
        Requires = [ "crl-mysql.service" ];
      };

      Service = {
        Restart = "always";
        ExecStartPre = [
          "${podman} wait --condition healthy crl-mysql"
        ];
      };

      Container = {
        ContainerName = "crl-backend";
        Image = "ghcr.io/prakishivu05-bot/campus-resolve-ledger/backend:latest";
        Pull = "always";
        Network = "crl.network";
        NetworkAlias = [ "backend" ];
        EnvironmentFile = [
          config.secretspec.secrets.scopes.crl-backend.path
          "${config.xdg.configHome}/crl/smtp.env"
        ];
        Environment = [
          "NODE_ENV=production"
          "PORT=5000"
          "TRUST_PROXY=1"
          "JWT_EXPIRES_IN=1d"
          "DB_HOST=mysql"
          "DB_PORT=3306"
          "DB_NAME=campus_resolve_ledger_prod"
          "DB_USER=crl_app"
          "DB_CONNECTION_LIMIT=10"
          "DB_SSL=false"
          "UPLOAD_STORAGE_DIR=/var/lib/crl/uploads"
          "LIFECYCLE_V2_ENABLED=false"
          "SCHEDULER_INTERVAL_MS=60000"
          "DISABLE_SCHEDULER=false"
          "AI_ENABLED=false"
          "AI_PRIMARY_PROVIDER=groq"
          "GROQ_MODEL=llama-3.3-70b-versatile"
          "EMAIL_ENABLED=false"
          "EMAIL_HOST="
          "EMAIL_PORT=587"
          "EMAIL_SECURE=false"
          "EMAIL_FROM="
          "EMAIL_REPLY_TO="
          "SMTP_HOST="
          "SMTP_PORT=587"
          "SMTP_SECURE=false"
          "SMTP_FROM="
        ];
        Volume = [
          "crl-uploads.volume:/var/lib/crl/uploads"
        ];
        NoNewPrivileges = true;
        DropCapability = [ "ALL" ];
        Label = [ "wud.watch.digest=true" ];
        HealthCmd = ''node -e "fetch('http://127.0.0.1:5000/api/health').then((r)=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"'';
        HealthInterval = "30s";
        HealthTimeout = "5s";
        HealthRetries = 3;
        HealthStartPeriod = "20s";
      };
    };

    "crl-frontend.container" = {
      Unit = {
        After = [ "crl-backend.service" ];
        Requires = [ "crl-backend.service" ];
      };

      Service = {
        Restart = "always";
        ExecStartPre = [
          "${podman} wait --condition healthy crl-backend"
        ];
      };

      Container = {
        ContainerName = "crl-frontend";
        Image = "ghcr.io/prakishivu05-bot/campus-resolve-ledger/frontend:latest";
        Pull = "always";
        Network = [
          "crl.network"
          "caddy.network"
        ];
        # Override unitDefaults' `--user 0:0` so nginx-unprivileged runs as its image USER (101)
        # instead of UID 0 attempting to chown /tmp/proxy_temp under DropCapability = [ "ALL" ].
        PodmanArgs = [ ];
        NoNewPrivileges = true;
        DropCapability = [ "ALL" ];
        Label = [ "wud.watch.digest=true" ];
        HealthCmd = "wget -qO- http://127.0.0.1:8080/healthz >/dev/null || exit 1";
        HealthInterval = "30s";
        HealthTimeout = "5s";
        HealthRetries = 3;
        HealthStartPeriod = "10s";
      };
    };
  };
}
