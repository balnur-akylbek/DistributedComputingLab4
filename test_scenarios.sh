#!/bin/bash
# Test Scenarios Script
# Run this on the Coordinator EC2 instance

# Load EC2 IPs
if [ -f "ec2_ips.conf" ]; then
    source ec2_ips.conf
else
    echo "❌ ec2_ips.conf not found!"
    echo "Please run deploy.sh first or manually create ec2_ips.conf"
    exit 1
fi

COORD_URL="http://localhost:8000"
PART_B_URL="http://${PART_B_IP}:8001"
PART_C_URL="http://${PART_C_IP}:8002"
CHECK_PARTS="${PART_B_URL},${PART_C_URL}"

echo "====================================="
echo "Distributed Transactions Test Suite"
echo "====================================="
echo ""

# Test 1: Successful 2PC Transaction
test_1() {
    echo "📸 TEST 1: Successful 2PC Transaction"
    echo "Expected: All participants vote YES, transaction commits"
    echo ""
    read -p "Press Enter to run test..."
    
    python3 client.py \
        --coordinator ${COORD_URL} \
        --tx-id 101 \
        --operation subtract \
        --value 10 \
        --protocol 2PC \
        --check-participants "${CHECK_PARTS}"
    
    echo ""
    echo "✅ Screenshot Point: Capture coordinator and participant logs"
    echo ""
    read -p "Press Enter to continue..."
}

# Test 2: Failed Transaction (Insufficient Balance)
test_2() {
    echo "📸 TEST 2: Failed Transaction (Insufficient Balance)"
    echo "Expected: Participant votes NO, transaction aborts"
    echo ""
    read -p "Press Enter to run test..."
    
    python3 client.py \
        --coordinator ${COORD_URL} \
        --tx-id 102 \
        --operation subtract \
        --value 200 \
        --protocol 2PC \
        --check-participants "${CHECK_PARTS}"
    
    echo ""
    echo "✅ Screenshot Point: Capture VOTE-NO and GLOBAL-ABORT"
    echo ""
    read -p "Press Enter to continue..."
}

# Test 3: Coordinator Crash (Manual - requires user action)
test_3() {
    echo "📸 TEST 3: Coordinator Crash Scenario (2PC Blocking)"
    echo "Expected: Participants stuck in READY state"
    echo ""
    echo "⚠️  MANUAL TEST:"
    echo "1. Start this transaction in a separate terminal"
    echo "2. Immediately press Ctrl+C on the coordinator terminal"
    echo "3. Observe participants blocked in READY state"
    echo ""
    echo "Command to run:"
    echo "python3 client.py --coordinator ${COORD_URL} --tx-id 103 --operation subtract --value 5 --protocol 2PC"
    echo ""
    echo "✅ Screenshot Point: Participants in READY state, coordinator crashed"
    echo ""
    read -p "Press Enter when test is complete..."
}

# Test 4: Participant Crash Before Vote
test_4() {
    echo "📸 TEST 4: Participant Crash Before Vote"
    echo "Expected: Coordinator timeout and abort"
    echo ""
    echo "⚠️  SETUP REQUIRED:"
    echo "1. On Participant B, restart with: python3 participant.py --id B --port 8001 --crash before_vote"
    echo "2. Keep Participant C running normally"
    echo "3. Restart coordinator"
    echo ""
    read -p "Press Enter when setup is complete..."
    
    python3 client.py \
        --coordinator ${COORD_URL} \
        --tx-id 104 \
        --operation subtract \
        --value 5 \
        --protocol 2PC
    
    echo ""
    echo "✅ Screenshot Point: Coordinator timeout and abort decision"
    echo ""
    echo "⚠️  CLEANUP: Restart Participant B without crash mode"
    read -p "Press Enter to continue..."
}

# Test 5: Successful 3PC Transaction
test_5() {
    echo "📸 TEST 5: Successful 3PC Transaction"
    echo "Expected: All three phases complete successfully"
    echo ""
    echo "⚠️  ENSURE: All participants restarted in normal mode"
    read -p "Press Enter to run test..."
    
    python3 client.py \
        --coordinator ${COORD_URL} \
        --tx-id 105 \
        --operation subtract \
        --value 10 \
        --protocol 3PC \
        --check-participants "${CHECK_PARTS}"
    
    echo ""
    echo "✅ Screenshot Point: All three phases (CAN-COMMIT, PRE-COMMIT, DO-COMMIT)"
    echo ""
    read -p "Press Enter to continue..."
}

# Test 6: 3PC Non-Blocking Behavior
test_6() {
    echo "📸 TEST 6: 3PC Non-Blocking Behavior"
    echo "Expected: Participants in PRE-COMMITTED state after coordinator crash"
    echo ""
    echo "⚠️  MANUAL TEST:"
    echo "1. Run this transaction in a separate terminal"
    echo "2. Wait for PRE-COMMIT phase to complete (~2 seconds)"
    echo "3. Press Ctrl+C on coordinator terminal"
    echo "4. Check participants are in PRE-COMMITTED state"
    echo ""
    echo "Command to run:"
    echo "python3 client.py --coordinator ${COORD_URL} --tx-id 106 --operation subtract --value 5 --protocol 3PC"
    echo ""
    echo "✅ Screenshot Point: Participants in PRE-COMMITTED state, coordinator crashed"
    echo ""
    read -p "Press Enter when test is complete..."
}

# Display menu
menu() {
    echo ""
    echo "====================================="
    echo "Select Test Scenario:"
    echo "====================================="
    echo "1. Successful 2PC Transaction"
    echo "2. Failed Transaction (Insufficient Balance)"
    echo "3. Coordinator Crash (2PC Blocking)"
    echo "4. Participant Crash Before Vote"
    echo "5. Successful 3PC Transaction"
    echo "6. 3PC Non-Blocking Behavior"
    echo "7. Run All Tests Sequentially"
    echo "0. Exit"
    echo ""
    read -p "Enter choice [0-7]: " choice
    
    case $choice in
        1) test_1; menu;;
        2) test_2; menu;;
        3) test_3; menu;;
        4) test_4; menu;;
        5) test_5; menu;;
        6) test_6; menu;;
        7) test_1; test_2; test_3; test_4; test_5; test_6; menu;;
        0) echo "Exiting..."; exit 0;;
        *) echo "Invalid choice"; menu;;
    esac
}

# Check if coordinator is running
check_coordinator() {
    echo "Checking if coordinator is running..."
    curl -s ${COORD_URL}/status/test > /dev/null 2>&1
    if [ $? -ne 0 ]; then
        echo "⚠️  Warning: Coordinator doesn't appear to be running"
        echo "Please start the coordinator first"
        echo ""
    else
        echo "✓ Coordinator is running"
        echo ""
    fi
}

check_coordinator
menu
