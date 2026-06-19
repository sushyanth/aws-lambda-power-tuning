# AWS Lambda Power Tuning

A hands-on example of using [AWS Lambda Power Tuning](https://github.com/alexcasalboni/aws-lambda-power-tuning) to find the optimal memory configuration for a CPU-bound Lambda function, balancing cost and performance.

The function in `functions/cpu-intensive/` computes prime numbers using the Sieve of Eratosthenes. It's intentionally CPU-bound so the effect of memory (and therefore CPU) allocation is measurable. The Terraform code in `terraform/` deploys the IAM role and Lambda function.

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.0
- AWS CLI configured with credentials (`aws configure` or environment variables)
- An AWS account with permissions to create Lambda functions and IAM roles

## Deploy the Lambda function

```bash
cd terraform
terraform init
terraform apply
```

The function deploys at 128MB by default. Save the `function_arn` from the output. You'll need it when configuring the power tuning execution.

To override defaults without editing files, create a `terraform.tfvars` in the terraform directory (it's gitignored):

```hcl
aws_region  = "us-east-1"
memory_size = 256
runtime     = "python3.14"
```

## Test the function manually

```bash
aws lambda invoke \
  --function-name cpu-intensive-sieve-of-eratosthenes \
  --payload '{"n": 50000}' \
  --cli-binary-format raw-in-base64-out \
  --region us-west-2 \
  output.json && cat output.json
```

Expected response:

```json
{
  "n": 50000,
  "prime_count": 5133,
  "largest_prime": 49999,
  "compute_time_ms": 8.4
}
```

`compute_time_ms` is the internal computation time. Lambda's billed duration also includes runtime initialization on cold starts.

## Run power tuning

### 1. Deploy the power tuning tool

Go to the [AWS Serverless Application Repository](https://serverlessrepo.aws.amazon.com/applications/arn:aws:serverlessrepo:us-east-1:451282441545:applications~aws-lambda-power-tuning) and click **Deploy**.

When prompted for parameters, set `lambdaResource` to your function's ARN instead of the default `*`. This scopes the tuning tool's IAM permissions to your function only.

### 2. Start a tuning execution

Copy the state machine ARN from the CloudFormation stack outputs, then start an execution:

```bash
aws stepfunctions start-execution \
  --state-machine-arn "arn:aws:states:<region>:<account-id>:stateMachine:powerTuningStateMachine" \
  --input '{
    "lambdaARN": "arn:aws:lambda:<region>:<account-id>:function:cpu-intensive-sieve-of-eratosthenes",
    "powerValues": [128, 256, 512, 1024, 1792, 3008],
    "num": 10,
    "payload": {"n": 50000},
    "parallelInvocation": false,
    "strategy": "cost"
  }'
```

Set `strategy` to `cost`, `speed`, or `balanced`. For `balanced`, add `"balancedWeight": 0.5` where 0.0 favors cost and 1.0 favors speed.

Use `parallelInvocation: false` for realistic results. Serial invocations reuse one container so you get one cold start averaged across the remaining warm runs. Parallel invocations spin up multiple containers at once and can skew results by amplifying cold start time.

### 3. Read the results

The execution output contains a `visualization` URL. Open it in a browser to see the cost and duration curves across all memory sizes.

```json
{
  "power": 512,
  "cost": 5.04e-8,
  "duration": 5.26
}
```

## Key finding: cheapest memory is not always the cheapest option

![Power tuning results for the balanced strategy across 128MB to 3008MB](docs/balanced-strategy-results.png)

Running cost-strategy tuning with serial invocations against this function showed that **512MB was cheaper per invocation than 128MB**.

Lambda pricing is based on GB-seconds (memory x duration). At 128MB, the function gets very little CPU and runs slowly. At 512MB, the extra CPU shortens execution enough that the total GB-seconds are lower, even though the per-unit rate is higher. Going above 1792MB hurts on both dimensions: cost rises sharply and duration barely improves because single-threaded Python cannot use more than one vCPU due to the GIL.

The optimal setting is different for every function and workload. Measure, don't guess.
