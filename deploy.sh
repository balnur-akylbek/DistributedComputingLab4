#!/bin/bash
# Deployment Helper Script
# This script helps you deploy the code to EC2 instances

echo "====================================="
echo "Distributed Transactions Deployment"
echo "====================================="
echo ""

# Check if transaction.pem exists
if [ ! -f "transaction.pem" ]; then
    echo "❌ Error: transaction.pem not found!"
    echo "Please place transaction.pem in the current directory"
    exit 1
fi

# Set correct permissions for key
chmod 400 transaction.pem
echo "✓ Set correct permissions for transaction.pem"
echo ""

# Get EC2 IPs from user
echo "Please enter your EC2 Public IP addresses:"
read -p "Coordinator IP: " COORD_IP
read -p "Participant B IP: " PART_B_IP
read -p "Participant C IP: " PART_C_IP

echo ""
echo "Deploying to:"
echo "  Coordinator: $COORD_IP"
echo "  Participant B: $PART_B_IP"
echo "  Participant C: $PART_C_IP"
echo ""

# Save IPs to config file for later use
cat > ec2_ips.conf << EOF
COORD_IP=$COORD_IP
PART_B_IP=$PART_B_IP
PART_C_IP=$PART_C_IP
EOF

echo "✓ Saved IP addresses to ec2_ips.conf"
echo ""

# Deploy to Coordinator
echo "📤 Deploying to Coordinator..."
scp -i transaction.pem -o StrictHostKeyChecking=no coordinator.py client.py ec2-user@${COORD_IP}:~/ 2>/dev/null
if [ $? -eq 0 ]; then
    echo "✓ Coordinator deployment successful"
else
    echo "❌ Coordinator deployment failed"
fi

# Deploy to Participant B
echo "📤 Deploying to Participant B..."
scp -i transaction.pem -o StrictHostKeyChecking=no participant.py ec2-user@${PART_B_IP}:~/ 2>/dev/null
if [ $? -eq 0 ]; then
    echo "✓ Participant B deployment successful"
else
    echo "❌ Participant B deployment failed"
fi

# Deploy to Participant C
echo "📤 Deploying to Participant C..."
scp -i transaction.pem -o StrictHostKeyChecking=no participant.py ec2-user@${PART_C_IP}:~/ 2>/dev/null
if [ $? -eq 0 ]; then
    echo "✓ Participant C deployment successful"
else
    echo "❌ Participant C deployment failed"
fi

echo ""
echo "====================================="
echo "✅ Deployment Complete!"
echo "====================================="
echo ""
echo "Next steps:"
echo ""
echo "1. Open 3 terminals and SSH into each EC2 instance:"
echo "   Terminal 1: ssh -i transaction.pem ec2-user@${COORD_IP}"
echo "   Terminal 2: ssh -i transaction.pem ec2-user@${PART_B_IP}"
echo "   Terminal 3: ssh -i transaction.pem ec2-user@${PART_C_IP}"
echo ""
echo "2. On each instance, install dependencies:"
echo "   pip3 install flask requests"
echo ""
echo "3. Start services in this order:"
echo "   Terminal 2: python3 participant.py --id B --port 8001"
echo "   Terminal 3: python3 participant.py --id C --port 8002"
echo "   Terminal 1: python3 coordinator.py --id COORD --port 8000 \\"
echo "               --participants \"B:http://${PART_B_IP}:8001,C:http://${PART_C_IP}:8002\""
echo ""
echo "4. Run test transaction (on Coordinator):"
echo "   python3 client.py --coordinator http://localhost:8000 --tx-id 101 --operation subtract --value 10 --protocol 2PC --check-participants \"http://${PART_B_IP}:8001,http://${PART_C_IP}:8002\""
echo ""
