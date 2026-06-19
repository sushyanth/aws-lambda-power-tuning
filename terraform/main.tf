terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../functions/cpu-intensive/lambda_function.py"
  output_path = "${path.module}/../functions/cpu-intensive/lambda_function.zip"
}
