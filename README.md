# Distributed Transactions Lab - 2PC/3PC Implementation

## Overview

This implementation demonstrates Two-Phase Commit (2PC) and Three-Phase Commit (3PC) protocols for distributed transactions.

## System Architecture

- **1 Coordinator**: Manages transaction protocol
- **2-3 Participants**: Resource managers that vote on transactions
- **Communication**: HTTP/REST API
- **Failure Model**: Crash-stop failures

## Prerequisites

- 3 EC2 instances (Amazon Linux 2 or Ubuntu)
- Python 3.6+
- Security group with ports 8000-8010 open
- SSH key pair (transaction.pem)

---

## 🚀 Quick Start Guide

### Step 1: Connect to EC2 Instances

Open 3 terminal windows:

**Terminal 1 - Coordinator:**

```bash
ssh -i transaction.pem ec2-user@<COORDINATOR_IP>
```

**Terminal 2 - Participant B:**

```bash
ssh -i transaction.pem ec2-user@<PARTICIPANT_B_IP>
```

**Terminal 3 - Participant C:**

```bash
ssh -i transaction.pem ec2-user@<PARTICIPANT_C_IP>
```

### Step 2: Install Dependencies (on each instance)

```bash
# Update system
sudo yum update -y  # For Amazon Linux
# OR
sudo apt update -y  # For Ubuntu

# Install Python and pip
sudo yum install python3 python3-pip -y  # Amazon Linux
# OR
sudo apt install python3 python3-pip -y  # Ubuntu

# Install required packages
pip3 install flask requests
```

### Step 3: Upload Code Files

On your **local machine**, upload files to each EC2 instance:

```bash
# Upload to Coordinator
scp -i transaction.pem coordinator.py ec2-user@<COORDINATOR_IP>:~/
scp -i transaction.pem client.py ec2-user@<COORDINATOR_IP>:~/

# Upload to Participant B
scp -i transaction.pem participant.py ec2-user@<PARTICIPANT_B_IP>:~/

# Upload to Participant C
scp -i transaction.pem participant.py ec2-user@<PARTICIPANT_C_IP>:~/
```

Make files executable:

```bash
chmod +x coordinator.py participant.py client.py
```

### Step 4: Start the Services

**IMPORTANT:** Replace `<IP_ADDRESS>` with actual EC2 public IPs

**Terminal 2 - Start Participant B:**

```bash
python3 participant.py --id B --port 8001
```

**Terminal 3 - Start Participant C:**

```bash
python3 participant.py --id C --port 8002
```

**Terminal 1 - Start Coordinator:**

```bash
python3 coordinator.py --id COORD --port 8000 \
  --participants "B:http://<PARTICIPANT_B_IP>:8001,C:http://<PARTICIPANT_C_IP>:8002"
```

---

---

## 🧪 Test Scenarios

### Test 1: Successful 2PC Transaction

**Terminal 1 (Coordinator node):**

```bash
python3 client.py \
  --coordinator http://localhost:8000 \
  --tx-id 101 \
  --operation subtract \
  --value 10 \
  --protocol 2PC \
  --check-participants "http://<PARTICIPANT_B_IP>:8001,http://<PARTICIPANT_C_IP>:8002"
```

---

### Test 2: Failed Transaction (Insufficient Balance)

```bash
python3 client.py \
  --coordinator http://localhost:8000 \
  --tx-id 102 \
  --operation subtract \
  --value 200 \
  --protocol 2PC \
  --check-participants "http://<PARTICIPANT_B_IP>:8001,http://<PARTICIPANT_C_IP>:8002"
```

---

### Test 3: Coordinator Crash Scenario (2PC Blocking)

**Terminal 2 - Restart Participant B without crash mode:**

```bash
# Press Ctrl+C to stop
python3 participant.py --id B --port 8001
```

**Terminal 3 - Restart Participant C without crash mode:**

```bash
# Press Ctrl+C to stop
python3 participant.py --id C --port 8002
```

**Terminal 1 - Start transaction, then KILL coordinator:**

```bash
# In a separate terminal on coordinator node
python3 client.py \
  --coordinator http://localhost:8000 \
  --tx-id 103 \
  --operation subtract \
  --value 5 \
  --protocol 2PC

# Immediately press Ctrl+C on coordinator terminal to simulate crash
```

---

### Test 4: Participant Crash Before Vote

**Terminal 2 - Restart Participant B with crash simulation:**

```bash
python3 participant.py --id B --port 8001 --crash before_vote
```

**Terminal 3 - Keep Participant C running normally**

**Terminal 1 - Restart coordinator and send transaction:**

```bash
python3 coordinator.py --id COORD --port 8000 \
  --participants "B:http://<PARTICIPANT_B_IP>:8001,C:http://<PARTICIPANT_C_IP>:8002"

# In another terminal
python3 client.py \
  --coordinator http://localhost:8000 \
  --tx-id 104 \
  --operation subtract \
  --value 5 \
  --protocol 2PC
```

---

### Test 5: Successful 3PC Transaction

**Terminal 2 & 3 - Restart participants normally:**

```bash
# Terminal 2
python3 participant.py --id B --port 8001

# Terminal 3
python3 participant.py --id C --port 8002
```

**Terminal 1:**

```bash
python3 client.py \
  --coordinator http://localhost:8000 \
  --tx-id 105 \
  --operation subtract \
  --value 10 \
  --protocol 3PC \
  --check-participants "http://<PARTICIPANT_B_IP>:8001,http://<PARTICIPANT_C_IP>:8002"
```

---

### Test 6: 3PC Non-Blocking Behavior

This demonstrates that 3PC can make progress even with coordinator failure in certain states.

**Terminal 1:**

```bash
python3 client.py \
  --coordinator http://localhost:8000 \
  --tx-id 106 \
  --operation subtract \
  --value 5 \
  --protocol 3PC

# Crash coordinator AFTER PRE-COMMIT phase (after ~2 seconds)
# Press Ctrl+C at the right moment
```

---

## 📊 Comparison Table for Report

| Feature                | 2PC                                             | 3PC                                      |
| ---------------------- | ----------------------------------------------- | ---------------------------------------- |
| **Phases**             | 2 (Prepare, Commit)                             | 3 (CanCommit, PreCommit, DoCommit)       |
| **Blocking**           | Yes (if coordinator fails after PREPARE)        | Non-blocking in certain states           |
| **Message Complexity** | 3n messages                                     | 5n messages                              |
| **Failure Handling**   | Cannot distinguish network partition from crash | Better handling with timeout assumptions |
| **Use Case**           | Simple, fast transactions                       | Systems requiring high availability      |

---

## 🐛 Failure Scenarios Explained

### Scenario A: Coordinator Crash After PREPARE (2PC Blocking)

1. Coordinator sends PREPARE to all participants
2. Participants vote YES and enter READY state
3. **Coordinator crashes before sending decision**
4. Participants are **blocked** - cannot commit or abort safely
5. **Limitation**: Participants don't know if others voted YES or NO

### Scenario B: Participant Crash Before Vote

1. Coordinator sends PREPARE to all participants
2. One participant crashes before responding
3. Coordinator times out waiting for vote
4. **Coordinator aborts transaction** (safe - no one committed)

### Scenario C: 3PC Non-Blocking After PRE-COMMIT

1. All participants vote YES (Phase 1)
2. Coordinator sends PRE-COMMIT (Phase 2)
3. All participants enter PRE-COMMITTED state
4. **Coordinator crashes before DO-COMMIT**
5. Participants know all others reached PRE-COMMITTED state
6. **Can safely commit** (with timeout and recovery protocol)

---

## 🔧 Troubleshooting

**Problem**: Connection refused

- **Solution**: Check security group allows ports 8000-8010
- Verify services are running on correct ports

**Problem**: Timeout errors

- **Solution**: Increase timeout in coordinator.py (self.timeout = 20)

**Problem**: ModuleNotFoundError

- **Solution**: Install dependencies: `pip3 install flask requests`
