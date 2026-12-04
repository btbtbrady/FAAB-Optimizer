# Create the Elastic Beanstalk application container
resource "aws_elastic_beanstalk_application" "app" {
  name        = var.app_name
  description = "FAAB Optimizer Python/Streamlit Web Application"
}

# Create the Elastic Beanstalk environment running Python 3.11
resource "aws_elastic_beanstalk_environment" "env" {
  name                = var.environment_name
  application         = aws_elastic_beanstalk_application.app.name
  solution_stack_name = "64bit Amazon Linux 2023 v4.3.0 running Python 3.11"

  # Use a single free-tier eligible EC2 instance
  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "InstanceType"
    value     = var.instance_type
  }

  setting {
    namespace = "aws:elasticbeanstalk:environment"
    name      = "EnvironmentType"
    value     = "SingleInstance"
  }

  # Route traffic to Streamlit's default port (8501)
  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "PORT"
    value     = "8501"
  }
}
