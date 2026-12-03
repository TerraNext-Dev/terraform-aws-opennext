action "aws_cloudfront_create_invalidation" "aws_cloudfront" {
  config {
    distribution_id = aws_cloudfront_distribution.cdn.id
    paths           = ["/*"]
  }
}

resource "terraform_data" "deploy_complete" {
  triggers_replace = var.upload_files ? sha256(join(",", [
    for f in sort(fileset("${local.opennext_root_build_path}/assets", "**")) :
    "${f}:${filemd5("${local.opennext_root_build_path}/assets/${f}")}"
  ])) : null

  lifecycle {
    action_trigger {
      events    = [before_create, before_update]
      condition = var.cdn_create_invalidation_after_deployment
      actions   = [action.aws_cloudfront_create_invalidation.aws_cloudfront]
    }
  }

  depends_on = [aws_s3_object.assets]
}
