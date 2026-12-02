
#!/bin/bash

# Security Group names
SECURITY_GROUPS=("roboshop-mongodb" "roboshop-redis" "roboshop-mysql" "roboshop-rabbitmq" "roboshop-catalogue" "roboshop-user" "roboshop-cart" "roboshop-shipping" "roboshop-payment")

# Get common Security Group ID
COMMON_SG_ID=$(aws ec2 describe-security-groups \
    --filters "Name=group-name,Values=roboshop-comman" \
    --query 'SecurityGroups[0].GroupId' \
    --output text)

if [ "$COMMON_SG_ID" == "None" ]; then
    echo "Common Security Group not found"
    exit 1
fi

# Get SSH CIDR from common Security Group
SSH_CIDR=$(aws ec2 describe-security-groups \
    --group-ids "$COMMON_SG_ID" \
    --query 'SecurityGroups[0].IpPermissions[?FromPort==`22` && ToPort==`22`].IpRanges[].CidrIp' \
    --output text)

if [ -z "$SSH_CIDR" ] || [ "$SSH_CIDR" == "None" ]; then
    echo "SSH CIDR not found in common Security Group"
    exit 1
fi

echo "Common SG ID: $COMMON_SG_ID"
echo "SSH CIDR: $SSH_CIDR"

# Loop through Security Groups
for sg_name in "${SECURITY_GROUPS[@]}"
do

    echo "Checking Security Group: $sg_name"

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

    # Add SSH rule from common SG
    for cidr in $SSH_CIDR
    do
        aws ec2 authorize-security-group-ingress \
            --group-id "$SG_ID" \
            --protocol tcp \
            --port 22 \
            --cidr "$cidr"

        if [ $? -eq 0 ]; then
            echo "SSH rule added to $sg_name"
        else
            echo "SSH rule already exists or failed for $sg_name"
        fi
    done

done

echo "All Security Groups processed successfully"
