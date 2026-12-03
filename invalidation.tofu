terraform {
  required_providers {
    external = {
      source  = "hashicorp/external"
      version = "~> 2.3"
    }
  }
}

data "external" "aws_cli" {
  count = var.cdn_create_invalidation_after_deployment ? 1 : 0

  program = ["sh", "-c", "if command -v aws >/dev/null 2>&1; then echo '{\"found\":\"true\"}'; else echo '{\"found\":\"false\"}'; fi"]
}

resource "terraform_data" "deploy_complete" {
  triggers_replace = var.upload_files ? sha256(join(",", [
    for f in sort(fileset("${local.opennext_root_build_path}/assets", "**")) :
    "${f}:${filemd5("${local.opennext_root_build_path}/assets/${f}")}"
  ])) : null

  lifecycle {
    precondition {
      condition     = !var.cdn_create_invalidation_after_deployment || data.external.aws_cli[0].result.found == "true"
      error_message = "The aws CLI was not found on PATH. It is required to create the CloudFront invalidation on OpenTofu. Install it, or set cdn_create_invalidation_after_deployment = false."
    }
  }

  provisioner "local-exec" {
    command = var.cdn_create_invalidation_after_deployment ? "aws cloudfront create-invalidation --distribution-id ${aws_cloudfront_distribution.cdn.id} --paths '/*' --output text" : "echo 'CloudFront invalidation disabled'"
  }

  depends_on = [aws_s3_object.assets]
}
