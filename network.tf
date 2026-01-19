resource "google_compute_network" "taskVPC" {
  name                    = "task03-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "publicSubnet" {
  name          = "task-public-subnet"
  region        = var.region
  network       = google_compute_network.taskVPC.id
  ip_cidr_range = "10.0.0.0/24"
}

resource "google_compute_firewall" "allow_web_80" {
  name    = "task-allow-web-80"
  network = google_compute_network.taskVPC.name

  direction = "INGRESS"

  source_ranges = ["0.0.0.0/0"]

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  target_tags = ["web"]
}

resource "google_compute_firewall" "allow_ssh" {
  name    = "task-allow-ssh"
  network = google_compute_network.taskVPC.name

  direction = "INGRESS"

  source_ranges = ["0.0.0.0/0"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  target_tags = ["ssh"]
}