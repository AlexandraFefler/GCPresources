resource "google_storage_bucket" "static-site" {
    name = "${var.region}-static-website"
    location = var.region

    uniform_bucket_level_access = true # not fine-grained ig

    website {
    main_page_suffix = "index1.html"
    not_found_page   = "404.html"
  }
}

# Uses ACL, not IAM. ACL - fine grained access, but this bucket is decided to be uniform kind of access. So it's a no
# resource "google_storage_bucket_access_control" "public_rule" { 
#     bucket = google_storage_bucket.static-site.name
#     role   = "READER"
#     entity = "allUsers" # not AllUsers?
# }

# Instead we'll use user-based permissions 
resource "google_storage_bucket_iam_member" "public_read" {
  bucket = google_storage_bucket.static-site.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}


resource "google_storage_bucket_object" "file_index1" {
    name = "index1.html"
    bucket = google_storage_bucket.static-site.name
    source = "${path.module}/bucket_storage/index1.html"
}

resource "google_storage_bucket_object" "file_404" {
    name = "404.html"
    bucket = google_storage_bucket.static-site.name
    source = "${path.module}/bucket_storage/404.html"
}