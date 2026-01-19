resource "google_compute_instance" "web_vm" {
  name         = "task-web-vm"
  machine_type = "e2-micro"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.publicSubnet.id

    # External IP to allow SSH access and open the app in browser
    access_config {}
  }

  tags = ["ssh", "web"]

  service_account { # not sure if needed here. I think the default vm SA is enough for just nginx from dockerhub (no GCR or anything)
    email  = "cicd-service-account@alexandra-fefler-sandbox.iam.gserviceaccount.com"
    scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }

  # Startup script:
  # - Installs docker, mariaDB client to use mysql later on
  # - Configures docker auth for Artifact Registry
  # - Runs the app container (port 5000)
  # -- takes a few minutes to load up fully after start 

metadata_startup_script = <<-EOT
  #!/bin/bash
  set -Eeuxo pipefail

  LOG=/var/log/startup-script.log
  exec > >(tee -a "$LOG") 2>&1
  trap 'ec=$?; echo "FAILED line=$LINENO cmd=$BASH_COMMAND exit=$ec"; exit $ec' ERR

  sleep 30

  # Ensure tools we need for debugging exist (dos2unix + curl)
  apt-get update -y
  apt-get install -y dos2unix curl ca-certificates

  # Write the real commands into a separate script file
  cat > /usr/local/bin/start-script-commands.sh <<'EOF'
  #!/bin/bash
  set -Eeuxo pipefail
  trap 'ec=$?; echo "INNER FAILED line=$LINENO cmd=$BASH_COMMAND exit=$ec"; exit $ec' ERR

  # Install ops agent (for memory metrics)
  cd /tmp
  curl -sSO https://dl.google.com/cloudagents/add-google-cloud-ops-agent-repo.sh
  bash add-google-cloud-ops-agent-repo.sh --also-install

  # Install docker + mariadb client
  apt-get update -y
  apt-get install -y docker.io mariadb-client

  systemctl enable --now docker

  echo "Running web app container..."
  docker rm -f web-app || true
  docker run -d --restart=always --name web-app \
    -p 80:80 \
    ${var.app_image}

  echo "SUCCESS"
  EOF

  chmod +x /usr/local/bin/start-script-commands.sh

  # Normalize line endings (if CRLF somehow got in)
  dos2unix /usr/local/bin/start-script-commands.sh || true

  # Run it
  /usr/local/bin/start-script-commands.sh
EOT


#   metadata_startup_script = <<-EOT
#   #!/bin/bash
#   set -Eeuxo pipefail

#   exec > >(tee -a /var/log/startup-script.log) 2>&1
#   trap 'ec=$?; echo "FAILED: line=$LINENO cmd=$BASH_COMMAND exit=$ec"; exit $ec' ERR

#   sleep 30

#   cat > /usr/local/bin/start-script-commands.sh <<'EOF'
#   #!/bin/bash
#   set -Eeuxo pipefail

#   # Install ops agent (for memory metrics)
#   cd /tmp
#   curl -sSO https://dl.google.com/cloudagents/add-google-cloud-ops-agent-repo.sh
#   bash add-google-cloud-ops-agent-repo.sh --also-install

#   # Update and install docker + mariadb client
#   apt-get update -y
#   apt-get install -y docker.io mariadb-client

#   systemctl enable --now docker

#   echo "Running web app container..."
#   docker rm -f web-app || true
#   docker run -d --restart=always --name web-app \
#     -p 80:80 \
#     ${var.app_image}

#   echo "DONE"
#   EOF

#   # Fix Windows CRLF if it exists (no need for dos2unix)
#   sed -i 's/\r$//' /usr/local/bin/start-script-commands.sh
#   chmod +x /usr/local/bin/start-script-commands.sh

#   # Run it
#   /usr/local/bin/start-script-commands.sh
# EOT


  # metadata_startup_script = <<-EOT
  #   #!/bin/bash
  #   set -exu

  #   sleep 30

  #   # Install ops agent (for memory metrics)
  #   cd /tmp
  #   sudo curl -sSO https://dl.google.com/cloudagents/add-google-cloud-ops-agent-repo.sh
  #   sudo bash add-google-cloud-ops-agent-repo.sh --also-install

  #   # Update and install mariaDB to use mysql later
  #   sudo apt-get update -y
  #   sudo apt-get install -y docker.io mariadb-client

  #   sudo systemctl enable --now docker

  #   echo "Running web app container..."
  #   sudo docker run -d --restart=always --name web-app \
  #     -p 80:80 \
  #     ${var.app_image}
  #   sleep 5
  #   EOT
}