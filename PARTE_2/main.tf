resource "aws_s3_bucket" "s3_bucket" {
    bucket = "alfonsos3bucket12112025"
}

resource "aws_s3_bucket_public_access_block" "public_access_block" {
  bucket = aws_s3_bucket.s3_bucket.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "bucket_policy" {
  bucket = aws_s3_bucket.s3_bucket.id

  policy = jsonencode({
      Version = "2012-10-17"
      Statement = [

      {
        Sid = "PublicReadGetObject"
        Effect = "Allow"
        Principal = "*"
        Action = "s3:GetObject"
        Resource = "${aws_s3_bucket.s3_bucket.arn}/*"
      }
    ]
  })
}

resource "aws_s3_bucket_website_configuration" "website_config" {
  bucket = aws_s3_bucket.s3_bucket.bucket

  index_document {
    suffix = "index.html"
  }
  error_document {
    key = "error.html"
  }
}

output "s3_static_website_url" {
  value = aws_s3_bucket_website_configuration.website_config.website_endpoint
  
}

resource "aws_s3_object" "index_file" {
  bucket = aws_s3_bucket.s3_bucket.bucket
  key    = "index.html"
  source = "./index.html"
  content_type = "text/html"
  #acl         = "public-read"
}

resource "aws_s3_object" "error_file" {
  bucket = aws_s3_bucket.s3_bucket.bucket
  key    = "error.html"
  source = "./error.html"
  content_type = "text/html"
  #acl         = "public-read"
}
