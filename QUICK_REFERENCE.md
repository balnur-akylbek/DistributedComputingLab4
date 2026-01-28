# QUICK REFERENCE GUIDE

## 🚀 Quick Start (5 Steps)

### Step 1: Upload Files to Your Local Machine
Download all files from the repository to your local machine where transaction.pem is located.

### Step 2: Deploy to EC2
```bash
chmod +x deploy.sh
./deploy.sh
```
Enter your 3 EC2 public IP addresses when prompted.

### Step 3: Install Dependencies on Each EC2
SSH into each instance and run:
```bash
pip3 install flask requests
```

### Step 4: Start Services (in 3 separate terminals)

**Terminal 1 - Coordinator:**
```bash
ssh -i transaction.pem ec2-user@<COORD_IP>
python3 coordinator.py --id COORD --port 8000 \
  --participants "B:http://<PART_B_IP>:8001,C:http://<PART_C_IP>:8002"
```

**Terminal 2 - Participant B:**
```bash
ssh -i transaction.pem ec2-user@<PART_B_IP>
python3 participant.py --id B --port 8001
```

**Terminal 3 - Participant C:**
```bash
ssh -i transaction.pem ec2-user@<PART_C_IP>
python3 participant.py --id C --port 8002
```

### Step 5: Run Tests
On Coordinator terminal (or 4th terminal):
```bash
chmod +x test_scenarios.sh
./test_scenarios.sh
```

---

## 📸 Screenshot Checklist

### Required Screenshots (8 total):

1. **System Initialization** ✓
   - All 3 terminals showing services started
   - Location: After Step 4

2. **Successful 2PC - Coordinator View** ✓
   - Shows PREPARE, votes, GLOBAL-COMMIT
   - Test: test_scenarios.sh → Option 1

3. **Successful 2PC - Participant View** ✓
   - Shows received PREPARE, VOTE-YES, COMMIT
   - Same test as #2, just different terminal

4. **Failed Transaction** ✓
   - Shows VOTE-NO, GLOBAL-ABORT
   - Test: test_scenarios.sh → Option 2

5. **2PC Blocking Scenario** ✓
   - Participants in READY state, coordinator crashed
   - Test: test_scenarios.sh → Option 3 (manual)

6. **Participant Crash Handling** ✓
   - Coordinator timeout and abort
   - Test: test_scenarios.sh → Option 4

7. **Successful 3PC** ✓
   - All 3 phases shown
   - Test: test_scenarios.sh → Option 5

8. **3PC Non-Blocking** ✓
   - Participants in PRE-COMMITTED, coordinator crashed
   - Test: test_scenarios.sh → Option 6 (manual)

---

## 🔧 Common Commands

### Check Participant Status
```bash
curl http://<PARTICIPANT_IP>:8001/status
```

### Manual Transaction Test
```bash
python3 client.py \
  --coordinator http://localhost:8000 \
  --tx-id 999 \
  --operation subtract \
  --value 10 \
  --protocol 2PC \
  --check-participants "http://<PART_B_IP>:8001,http://<PART_C_IP>:8002"
```

### Restart with Crash Mode
```bash
python3 participant.py --id B --port 8001 --crash before_vote
# OR
python3 participant.py --id B --port 8001 --crash after_vote
# OR
python3 participant.py --id B --port 8001 --crash before_commit
```

---

## ⚠️ Troubleshooting

### "Connection refused"
- Check security group allows ports 8000-8010
- Verify service is running: `ps aux | grep python`
- Check correct IP address is used

### "ModuleNotFoundError: flask"
```bash
pip3 install flask requests
```

### "Timeout" errors
- Increase timeout in coordinator.py line 26:
  ```python
  self.timeout = 20  # Increase from 10
  ```

### Can't SSH
```bash
chmod 400 transaction.pem
ssh -i transaction.pem ec2-user@<IP>
```

### Wrong user?
Try `ubuntu@<IP>` instead of `ec2-user@<IP>` if using Ubuntu AMI

---

## 📝 Report Template Outline

### 1. Introduction (0.5 page)
- What are distributed transactions?
- Why do we need 2PC/3PC?
- Lab objectives

### 2. System Design (1 page)
- Architecture diagram (3 nodes)
- State machines for coordinator and participants
- Communication protocol (HTTP/REST)

### 3. Implementation (1.5 pages)
- Key code sections explained
- 2PC implementation
- 3PC implementation
- State management

### 4. Testing & Results (2 pages)
- **Include all 8 screenshots**
- Test 1: Successful 2PC (Screenshots 2-3)
- Test 2: Failed transaction (Screenshot 4)
- Test 3: Coordinator crash (Screenshot 5)
- Test 4: Participant crash (Screenshot 6)
- Test 5: Successful 3PC (Screenshot 7)
- Test 6: 3PC non-blocking (Screenshot 8)

### 5. Analysis (1 page)
- 2PC vs 3PC comparison table
- Blocking vs non-blocking behavior
- When to use each protocol

### 6. Conclusion (0.5 page)
- Key learnings
- Limitations observed
- Real-world applications

**Total: ~6 pages + code appendix**

---

## 🎯 Grading Rubric Mapping

| Criterion | Points | How to Achieve |
|-----------|--------|----------------|
| Correct 2PC | 30 | Tests 1-4, Screenshots 2-6 |
| Failure scenario | 20 | Tests 3-4, Screenshots 5-6 |
| Clear logs | 10 | All screenshots show timestamps & states |
| Correct 3PC | 30 | Tests 5-6, Screenshots 7-8 |
| Explanation | 10 | Report section 5 (Analysis) |

---

## 🕐 Time Estimate

- Setup & Deployment: 30 min
- Running Tests: 30 min
- Taking Screenshots: 15 min
- Writing Report: 60 min
- **Total: ~2.5 hours**

---

## 📦 File Checklist

Before submission:
- [ ] coordinator.py
- [ ] participant.py
- [ ] client.py
- [ ] README.md
- [ ] All 8 screenshots
- [ ] Report (PDF)
- [ ] ec2_ips.conf (for reference)

---

## 💡 Pro Tips

1. **Use tmux or screen** to manage multiple sessions on one SSH connection
2. **Keep a terminal log** for easy screenshot capture
3. **Test each scenario twice** - once for screenshots, once to verify
4. **Document your EC2 IPs** in ec2_ips.conf for easy reference
5. **Stop instances when done** to save AWS credits

---

## 📞 Quick Help

**Lab stuck?**
1. Check all services are running
2. Verify security group settings
3. Test with curl commands
4. Check coordinator/participant logs
5. Restart services in correct order

**Need to reset?**
1. Stop all services (Ctrl+C)
2. Restart participants first
3. Then restart coordinator
4. Run fresh transaction

---

Good luck with your lab! 🚀
