resource "aws_instance" "jenkins" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[0].id
  key_name               = var.key_pair_name
  vpc_security_group_ids = [aws_security_group.jenkins.id]
  iam_instance_profile   = aws_iam_instance_profile.jenkins_instance_profile.name

  user_data = file("${path.module}/user_data/jenkins_user_data.sh")

  tags = { Name = "${var.project_name}-jenkins" }
}
