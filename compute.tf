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
    set -exu

    sleep 30

    # Install ops agent (for memory metrics)
    cd /tmp
    curl -sSO https://dl.google.com/cloudagents/add-google-cloud-ops-agent-repo.sh
    sudo bash add-google-cloud-ops-agent-repo.sh --also-install

    # Update and install mariaDB to use mysql later
    apt-get update -y
    apt-get install -y docker.io mariadb-client

    systemctl enable --now docker

    echo "Configuring Docker auth for Artifact Registry..."
    gcloud auth configure-docker us-central1-docker.pkg.dev --quiet

    echo "Running web app container..."
    docker run -d --restart=always --name web-app \
      -p 80:80 \
      ${var.app_image}
    sleep 5
    EOT
}