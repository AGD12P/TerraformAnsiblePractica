resource "aws_vpc" "alf_vpc" {
    cidr_block = "10.0.0.0/16"
    enable_dns_support = true
    enable_dns_hostnames = true
    tags = {
        Name = "AlfonsoTerraformVPC"
    }
}

resource "aws_subnet" "public_subnet_1" {
    vpc_id = aws_vpc.alf_vpc.id
    cidr_block = "10.0.0.0/24"
    availability_zone = "us-east-1a"
}

resource "aws_subnet" "public_subnet_2" {
    vpc_id = aws_vpc.alf_vpc.id
    cidr_block = "10.0.1.0/24"
    availability_zone = "us-east-1b"
}

resource "aws_internet_gateway" "igw" {
    vpc_id = aws_vpc.alf_vpc.id
}

resource "aws_route_table" "alf_rt" {
    vpc_id = aws_vpc.alf_vpc.id
    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.igw.id
    }  
}

resource "aws_route_table_association" "public_subnet" {
    subnet_id = aws_subnet.public_subnet_1.id
    route_table_id = aws_route_table.alf_rt.id
}
resource "aws_security_group" "AlfWebSG" {
    name = "Alf_web_SG"
    description = "Allow HTTP, HTTPS, SSH. WebServer security group"
    vpc_id = aws_vpc.alf_vpc.id

    ingress {
        description = "HTTP"
        from_port = 80
        to_port = 80
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }
    ingress {
        description = "HTTPS"
        from_port = 443
        to_port = 443
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }
    ingress {
        description = "SSH"
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    } 
    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_security_group" "AlfdbSG" {
    name = "Alf_db_SG"
    description = "Allow MySQL from webserver"
    vpc_id = aws_vpc.alf_vpc.id

    ingress {
        description = "MySQL from webserver"
        from_port = 3306
        to_port = 3306
        protocol = "tcp"
        security_groups = [aws_security_group.AlfWebSG.id]
    }
    ingress {
        description = "Allow SSH from webserver (JumpHost)"
        from_port = 22
        to_port = 22
        protocol = "tcp"
        #security_groups = [aws_security_group.AlfWebSG.id]
        cidr_blocks = ["0.0.0.0/0"]
    }
    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_key_pair" "mykey" {
    key_name = "terraform-key"
    public_key = file("./my-key.pub")  
}

resource "aws_instance" "web_ec2" {
    ami = "ami-0ecb62995f68bb549"
    instance_type = "t3.micro"
    vpc_security_group_ids = [aws_security_group.AlfWebSG.id]
    subnet_id = aws_subnet.public_subnet_1.id
    associate_public_ip_address = true

    key_name = aws_key_pair.mykey.key_name
    tags = {
        Name = "AlfWeb"
        role = "alfweb"
    }

    user_data = <<EOF
#!/bin/bash
apt update -y
apt install -y apache2
systemctl enable apache2
systemctl start apache2
EOF
}


resource "aws_instance" "db_ec2" {
    ami = "ami-0ecb62995f68bb549"
    instance_type = "t3.micro"
    subnet_id = aws_subnet.public_subnet_2.id
    vpc_security_group_ids = [aws_security_group.AlfdbSG.id]
    associate_public_ip_address = true
    key_name = aws_key_pair.mykey.key_name
    tags ={
        Name = "Alfdb"
        role = "alfdb"
    }
    
    user_data = <<EOF
#!/bin/bash
apt update
apt install -y mysql-server
systemctl enable mysql
systemctl start mysql
EOF

}

###
output "webserver_public_dns" {
    value = aws_instance.web_ec2.public_dns
}

output "webserver_public_ip" {
    value = aws_instance.web_ec2.public_ip
}

output "db_public_ip" {
    value = aws_instance.db_ec2.public_ip
}
