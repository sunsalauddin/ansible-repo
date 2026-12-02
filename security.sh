
#!/bin/bash

# Security Group names
SECURITY_GROUPS=("roboshop-mongodb" "roboshop-redis" "roboshop-mysql" "roboshop-rabbitmq" "roboshop-catalogue" "roboshop-user" "roboshop-cart" "roboshop-shipping" "roboshop-payment")

# Loop through Security Groups
for sg_name in "${SECURITY_GROUPS[@]}"
do

    echo "Checking Security Group: $sg_name"

    # Check whether Security Group exists
    SG_ID=$(aws ec2 describe-security-groups \
        --filters "Name=group-name,Values=$sg_name" \
        --query 'SecurityGroups[0].GroupId' \
        --output text)

    if [ "$SG_ID" == "None" ]; then

        echo "Creating Security Group: $sg_name"

        SG_ID=$(aws ec2 create-security-group \
            --group-name "$sg_name" \
            --description "Security Group for $sg_name" \
            --query 'GroupId' \
            --output text)

        if [ $? -ne 0 ]; then
            echo "Failed to create $sg_name"
            exit 1
        fi

        echo "Created successfully: $SG_ID"

    else
        echo "$sg_name already exists: $SG_ID"
    fi

    # Allow SSH connection
    aws ec2 authorize-security-group-ingress \
        --group-id "$SG_ID" \
        --protocol tcp \
        --port 22 \

    echo "SSH rule configured for $sg_name"

done

echo "All Security Groups created successfully"

~
~

