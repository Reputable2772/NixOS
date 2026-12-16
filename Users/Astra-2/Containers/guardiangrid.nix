{ }
# {
#   osConfig,
#   config,
#   lib,
#   ...
# }:
# let
#   podman = lib.getExe osConfig.virtualisation.podman.package;
# in
# {
#   secretspec.config = {
#     profiles.astra-2 = {
#       JWT_ACCESS_SECRET = {
#         description = "JWT access token signing secret for GuardianGrid.";
#         type = "password";
#         generate = true;
#       };
#       JWT_REFRESH_SECRET = {
#         description = "JWT refresh token signing secret for GuardianGrid.";
#         type = "password";
#         generate = true;
#       };
#       CORS_ALLOWED_ORIGINS = {
#         description = "Comma-separated allowed CORS origins for GuardianGrid backend.";
#         composed = "https://guardiangrid.\${HOST_DOMAIN},https://guardiangrid-admin.\${HOST_DOMAIN}";
#       };
#       SMTP_USER = {
#         description = "Optional SMTP username for GuardianGrid alert emails.";
#         required = false;
#         default = "";
#       };
#       SMTP_PASS = {
#         description = "Optional SMTP password for GuardianGrid alert emails.";
#         type = "password";
#         required = false;
#         default = "";
#       };
#       SMTP_FROM = {
#         description = "Sender address for GuardianGrid alert emails.";
#         composed = "GuardianGrid Alerts <\${SMTP_USER}>";
#       };
#     };

#     scopes.guardiangrid-backend.secrets = [
#       "JWT_ACCESS_SECRET"
#       "JWT_REFRESH_SECRET"
#       "CORS_ALLOWED_ORIGINS"
#       "SMTP_USER"
#       "SMTP_PASS"
#       "SMTP_FROM"
#     ];
#   };

#   containers.caddy.services = {
#     guardiangrid = "guardiangrid-frontend:80";
#     guardiangrid-admin = "guardiangrid-admin:80";
#   };

#   programs.quadlets.quadlets = {
#     "guardiangrid.network".Network = {
#       NetworkName = "guardiangrid";
#       Driver = "bridge";
#     };

#     "guardiangrid-mongo.volume".Volume.VolumeName = "guardiangrid-mongo";

#     "guardiangrid-mongo.container" = {
#       Container = {
#         ContainerName = "guardiangrid-mongo";
#         Image = "docker.io/library/mongo:7";
#         Pull = "always";
#         Network = "guardiangrid.network";
#         NetworkAlias = [ "mongo" ];
#         Volume = [
#           "guardiangrid-mongo.volume:/data/db"
#         ];
#         Label = [ "wud.watch.digest=true" ];
#         HealthCmd = "bash -c 'exec 3<>/dev/tcp/127.0.0.1/27017' ";
#         HealthInterval = "30s";
#         HealthTimeout = "10s";
#         HealthRetries = 5;
#         HealthStartPeriod = "20s";
#       };

#       Service.Restart = "always";
#     };

#     "guardiangrid-backend.container" = {
#       Unit = {
#         After = [ "guardiangrid-mongo.service" ];
#         Requires = [ "guardiangrid-mongo.service" ];
#       };

#       Service = {
#         Restart = "always";
#         ExecStartPre = [
#           "${podman} wait --condition healthy guardiangrid-mongo"
#         ];
#       };

#       Container = {
#         ContainerName = "guardiangrid-backend";
#         Image = "ghcr.io/utpalkumar-18/guardiangrid-backend:latest";
#         Pull = "always";
#         Network = "guardiangrid.network";
#         NetworkAlias = [ "backend" ];
#         EnvironmentFile = config.secretspec.secrets.scopes.guardiangrid-backend.path;
#         Environment = [
#           "NODE_ENV=production"
#           "PORT=5000"
#           "MONGODB_URI=mongodb://mongo:27017/guardiangrid"
#           "ACCESS_TOKEN_EXPIRY=15m"
#           "REFRESH_TOKEN_EXPIRY=7d"
#           "ESCALATION_TIER2_SECONDS=180"
#           "ESCALATION_TIER3_SECONDS=120"
#           "ESCALATION_EXPIRE_SECONDS=300"
#           "SMTP_HOST=smtp.gmail.com"
#           "SMTP_PORT=587"
#           "SMTP_SECURE=false"
#         ];
#         NoNewPrivileges = true;
#         DropCapability = [ "ALL" ];
#         Label = [ "wud.watch.digest=true" ];
#         HealthCmd = ''node -e "fetch('http://127.0.0.1:5000/api/health').then((r)=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"'';
#         HealthInterval = "30s";
#         HealthTimeout = "15s";
#         HealthRetries = 3;
#         HealthStartPeriod = "20s";
#       };
#     };

#     "guardiangrid-frontend.container" = {
#       Unit = {
#         After = [ "guardiangrid-backend.service" ];
#         Requires = [ "guardiangrid-backend.service" ];
#       };

#       Service = {
#         Restart = "always";
#         ExecStartPre = [
#           "${podman} wait --condition healthy guardiangrid-backend"
#         ];
#       };

#       Container = {
#         ContainerName = "guardiangrid-frontend";
#         Image = "ghcr.io/utpalkumar-18/guardiangrid-frontend:latest";
#         Pull = "always";
#         Network = [
#           "guardiangrid.network"
#           "caddy.network"
#         ];
#         NoNewPrivileges = true;
#         Label = [ "wud.watch.digest=true" ];
#         HealthCmd = "wget -qO- http://127.0.0.1/ >/dev/null || exit 1";
#         HealthInterval = "30s";
#         HealthTimeout = "5s";
#         HealthRetries = 3;
#         HealthStartPeriod = "10s";
#       };
#     };

#     "guardiangrid-admin.container" = {
#       Unit = {
#         After = [ "guardiangrid-backend.service" ];
#         Requires = [ "guardiangrid-backend.service" ];
#       };

#       Service = {
#         Restart = "always";
#         ExecStartPre = [
#           "${podman} wait --condition healthy guardiangrid-backend"
#         ];
#       };

#       Container = {
#         ContainerName = "guardiangrid-admin";
#         Image = "ghcr.io/utpalkumar-18/guardiangrid-admin:latest";
#         Pull = "always";
#         Network = [
#           "guardiangrid.network"
#           "caddy.network"
#         ];
#         NoNewPrivileges = true;
#         Label = [ "wud.watch.digest=true" ];
#         HealthCmd = "wget -qO- http://127.0.0.1/ >/dev/null || exit 1";
#         HealthInterval = "30s";
#         HealthTimeout = "5s";
#         HealthRetries = 3;
#         HealthStartPeriod = "10s";
#       };
#     };
#   };
# }
