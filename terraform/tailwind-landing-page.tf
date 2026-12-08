resource "aws_iam_role" "github_terraform_deploy" {
  name = "TailwindLandingPageDeployRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.github.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
          StringLike = {
            # IMPORTANT: restrict to your repo
            "token.actions.githubusercontent.com:sub" = "repo:jmlomen@*/tailwind-landing-page-template@*:ref:refs/heads/main"
          }
        }
      }
    ]
  })
}

resource "aws_iam_policy" "terraform_minimal" {
  name        = "TerraformMinimalPermissions"
  description = "Minimal permissions for Terraform backend + read-only IAM"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # --- Read-only IAM (safe + recommended) ---
      {
        Effect = "Allow"
        Action = [
          "iam:GetRole",
          "iam:ListRolePolicies",
          "iam:GetRolePolicy",
          "iam:ListAttachedRolePolicies"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "iam:CreateRole",
          "iam:DeleteRole",
          "iam:UpdateAssumeRolePolicy",
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy",
          "iam:PassRole"
        ]
        Resource = [
          "arn:aws:iam::715831355634:role/simple-next-execution",
          "arn:aws:iam::715831355634:role/simple-next-task"
        ]
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = "arn:aws:iam::715831355634:role/lambda-execution"
        Condition = {
          StringEquals = {
            "iam:PassedToService" = "lambda.amazonaws.com"
          }
        }
      },
      {
        Effect   = "Allow"
        Action   = "iam:CreateServiceLinkedRole"
        Resource = "arn:aws:iam::715831355634:role/aws-service-role/elasticloadbalancing.amazonaws.com/AWSServiceRoleForElasticLoadBalancing"
        Condition = {
          StringEquals = {
            "iam:AWSServiceName" = "elasticloadbalancing.amazonaws.com"
          }
        }
      },
      # --- Applications may require additional permissions, e.g. for S3, CloudFront, etc. ---
      # --- S3 ---
      {
        Effect   = "Allow"
        Action   = "s3:*"
        Resource = "*"
      },

      # --- VPC ---
      {
        Effect = "Allow"
        Action = [
          "ec2:CreateVpc",
          "ec2:DeleteVpc",
          "ec2:ModifyVpcAttribute",
          "ec2:DescribeVpcs",
          "ec2:DescribeVpcAttribute",
          "ec2:CreateSubnet",
          "ec2:DeleteSubnet",
          "ec2:ModifySubnetAttribute",
          "ec2:DescribeSubnets",
          "ec2:CreateInternetGateway",
          "ec2:DeleteInternetGateway",
          "ec2:AttachInternetGateway",
          "ec2:DetachInternetGateway",
          "ec2:DescribeInternetGateways",
          "ec2:DescribeNetworkInterfaces",
          "ec2:CreateRouteTable",
          "ec2:DeleteRouteTable",
          "ec2:AssociateRouteTable",
          "ec2:DisassociateRouteTable",
          "ec2:CreateRoute",
          "ec2:DeleteRoute",
          "ec2:DescribeRouteTables",
          "ec2:DescribeAvailabilityZones",
          "ec2:DescribeAccountAttributes",
          "ec2:GetSecurityGroupsForVpc",
          "ec2:CreateSecurityGroup",
          "ec2:DeleteSecurityGroup",
          "ec2:DescribeSecurityGroups",
          "ec2:AuthorizeSecurityGroupIngress",
          "ec2:AuthorizeSecurityGroupEgress",
          "ec2:RevokeSecurityGroupIngress",
          "ec2:RevokeSecurityGroupEgress",
          "ec2:CreateTags",
          "ec2:DeleteTags"
        ]
        Resource = "*"
      },

      # --- ECS cluster ---
      {
        Effect = "Allow"
        Action = [
          "ecs:CreateCluster",
          "ecs:DescribeClusters",
          "ecs:DeleteCluster",
          "ecs:ListTagsForResource"
        ]
        Resource = "arn:aws:ecs:ap-southeast-2:715831355634:cluster/simple-next"
      },
      {
        Effect = "Allow"
        Action = [
          "ecs:RegisterTaskDefinition",
          "ecs:ListTagsForResource"
        ]
        Resource = "arn:aws:ecs:ap-southeast-2:715831355634:task-definition/simple-next:*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecs:DescribeTaskDefinition",
          "ecs:DeregisterTaskDefinition"
        ]
        Resource = "*"
      },

      {
        Effect = "Allow"
        Action = [
          "ecs:CreateService",
          "ecs:UpdateService",
          "ecs:DeleteService",
          "ecs:DescribeServices",
          "ecs:ListTagsForResource"
        ]
        Resource = "arn:aws:ecs:ap-southeast-2:715831355634:service/simple-next/simple-next"
      },

      # --- API Gateway ---
      {
        Effect = "Allow"
        Action = [
          "apigateway:POST"
        ]
        Resource = "arn:aws:apigateway:ap-southeast-2::/apis"
      },
      {
        Effect = "Allow"
        Action = [
          "apigateway:POST",
          "apigateway:GET",
          "apigateway:DELETE"
        ]
        Resource = "arn:aws:apigateway:ap-southeast-2::/apis/*"
      },

      # --- Glue Data Catalog ---
      {
        Effect = "Allow"
        Action = [
          "glue:CreateDatabase",
          "glue:CreateTable",
          "glue:DeleteDatabase",
          "glue:DeleteTable",
          "glue:GetDatabase",
          "glue:GetTags"
        ]
        Resource = [
          "arn:aws:glue:ap-southeast-2:715831355634:catalog",
          "arn:aws:glue:ap-southeast-2:715831355634:database/skinkandy_analytics",
          "arn:aws:glue:ap-southeast-2:715831355634:table/skinkandy_analytics/gold_events"
        ]
      },
      {
        Effect = "Allow"
        Action = "glue:DeleteDatabase"
        Resource = [
          "arn:aws:glue:ap-southeast-2:715831355634:table/skinkandy_analytics/*",
          "arn:aws:glue:ap-southeast-2:715831355634:userDefinedFunction/skinkandy_analytics/*"
        ]
      },
      # --- Athena workgroup ---
      {
        Effect = "Allow"
        Action = [
          "athena:CreateWorkGroup",
          "athena:DeleteWorkGroup",
          "athena:GetWorkGroup",
          "athena:ListTagsForResource"
        ]
        Resource = "arn:aws:athena:ap-southeast-2:715831355634:workgroup/skinkandy-analytics"
      },

      # --- Lambda function ---
      {
        Effect = "Allow"
        Action = [
          "lambda:CreateFunction",
          "lambda:GetFunction",
          "lambda:GetPolicy",
          "lambda:ListVersionsByFunction",
          "lambda:GetFunctionCodeSigningConfig",
          "lambda:UpdateFunctionCode",
          "lambda:UpdateFunctionConfiguration",
          "lambda:AddPermission",
          "lambda:RemovePermission",
          "lambda:DeleteFunction"
        ]
        Resource = [
          "arn:aws:lambda:ap-southeast-2:715831355634:function:tailwind-python-api",
          "arn:aws:lambda:ap-southeast-2:715831355634:function:tailwind-skinkandy-gold-transform"
        ]
      },

      # --- CloudWatch log group ---
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:DeleteLogGroup",
          "logs:ListTagsForResource",
          "logs:PutRetentionPolicy"
        ]
        Resource = "arn:aws:logs:ap-southeast-2:715831355634:log-group:/ecs/simple-next"
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:DeleteLogGroup",
          "logs:ListTagsForResource",
          "logs:PutRetentionPolicy"
        ]
        Resource = [
          "arn:aws:logs:ap-southeast-2:715831355634:log-group:/aws/lambda/tailwind-python-api",
          "arn:aws:logs:ap-southeast-2:715831355634:log-group:/aws/lambda/tailwind-skinkandy-gold-transform"
        ]
      },
      {
        Effect   = "Allow"
        Action   = "logs:DescribeLogGroups"
        Resource = "*"
      },

      # --- Application load balancer ---
      {
        Effect = "Allow"
        Action = [
          "elasticloadbalancing:AddTags",
          "elasticloadbalancing:CreateListener",
          "elasticloadbalancing:CreateLoadBalancer",
          "elasticloadbalancing:CreateTargetGroup",
          "elasticloadbalancing:DeleteListener",
          "elasticloadbalancing:DeleteLoadBalancer",
          "elasticloadbalancing:DeleteTargetGroup",
          "elasticloadbalancing:DescribeCapacityReservation",
          "elasticloadbalancing:DescribeListeners",
          "elasticloadbalancing:DescribeListenerAttributes",
          "elasticloadbalancing:DescribeLoadBalancerAttributes",
          "elasticloadbalancing:DescribeLoadBalancers",
          "elasticloadbalancing:DescribeTags",
          "elasticloadbalancing:DescribeTargetGroupAttributes",
          "elasticloadbalancing:DescribeTargetGroups",
          "elasticloadbalancing:ModifyListener",
          "elasticloadbalancing:ModifyListenerAttributes",
          "elasticloadbalancing:ModifyLoadBalancerAttributes",
          "elasticloadbalancing:ModifyTargetGroup",
          "elasticloadbalancing:ModifyTargetGroupAttributes",
          "elasticloadbalancing:RemoveTags"
        ]
        Resource = "*"
      },

      # --- ECR (for containerized applications) ---
      {
        "Effect" : "Allow",
        "Action" : "ecr:GetAuthorizationToken",
        "Resource" : "*"
      },
      {
        "Effect" : "Allow",
        "Action" : [
          "ecr:CreateRepository",
          "ecr:DeleteRepository",
          "ecr:DescribeRepositories",
          "ecr:ListTagsForResource",
          "ecr:PutImageScanningConfiguration",
          "ecr:PutImageTagMutability",
          "ecr:GetLifecyclePolicy",
          "ecr:PutLifecyclePolicy",
          "ecr:DeleteLifecyclePolicy",
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage"
        ],
        "Resource" : "arn:aws:ecr:ap-southeast-2:715831355634:repository/simple-next"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "terraform_minimal_attach" {
  role       = aws_iam_role.github_terraform_deploy.name
  policy_arn = aws_iam_policy.terraform_minimal.arn
}


