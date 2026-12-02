
#!/bin/bash

# Security Group names
SECURITY_GROUPS=("roboshop-mongodb" "roboshop-redis" "roboshop-mysql" "roboshop-rabbitmq" "roboshop-catalogue" "roboshop-user" "roboshop-cart" "roboshop-shipping" "roboshop-payment")

# Get Common Security Group ID
COMMON_SG_ID=$(aws ec2 describe-security-groups \
    --filters "Name=group-name,Values=roboshop-common" \
    --query 'SecurityGroups[0].GroupId' \
    --output text)

if [ "$COMMON_SG_ID" == "None" ] || [ -z "$COMMON_SG_ID" ]; then
    echo "Common Security Group not found"
    exit 1
fi

# Get VPC ID of Common Security Group
VPC_ID=$(aws ec2 describe-security-groups \
    --group-ids "$COMMON_SG_ID" \
    --query 'SecurityGroups[0].VpcId' \
    --output text)

echo "Common SG ID: $COMMON_SG_ID"
echo "VPC ID: $VPC_ID"

# Loop through Security Groups
for sg_name in "${SECURITY_GROUPS[@]}"
do

    echo "Checking Security Group: $sg_name"

    # Check whether Security Group exists
    SG_ID=$(aws ec2 describe-security-groups \
        --filters "Name=group-name,Values=$sg_name" "Name=vpc-id,Values=$VPC_ID" \
        --query 'SecurityGroups[0].GroupId' \
        --output text)

    if [ "$SG_ID" == "None" ] || [ -z "$SG_ID" ]; then

        echo "Creating Security Group: $sg_name"

        SG_ID=$(aws ec2 create-security-group \
            --group-name "$sg_name" \
            --description "Security Group for $sg_name" \
            --vpc-id "$VPC_ID" \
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

    # Allow SSH from Common Security Group
    aws ec2 authorize-security-group-ingress \
        --group-id "$SG_ID" \
        --protocol tcp \
        --port 22 \
        --source-group "$COMMON_SG_ID"

    if [ $? -eq 0 ]; then
        echo "SSH rule added successfully to $sg_name"
    else
        echo "SSH rule already exists or failed for $sg_name"
    fi

done

echo "All Security Groups processed successfully"
