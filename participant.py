#!/usr/bin/env python3
"""
Distributed Transaction Participant
Implements both 2PC and 3PC protocols
"""

import sys
import time
import argparse
from flask import Flask, request, jsonify
from threading import Lock
from enum import Enum
import logging
import random

logging.basicConfig(level=logging.INFO, format='[%(asctime)s] %(message)s')

class TransactionState(Enum):
    INIT = "INIT"
    READY = "READY"
    PRE_COMMITTED = "PRE_COMMITTED"
    COMMITTED = "COMMITTED"
    ABORTED = "ABORTED"

class Transaction:
    def __init__(self, tx_id, operation, value):
        self.tx_id = tx_id
        self.operation = operation
        self.value = value
        self.state = TransactionState.INIT
        self.old_value = None
        self.new_value = None

class Participant:
    def __init__(self, node_id, port, crash_mode=None):
        self.node_id = node_id
        self.port = port
        self.transactions = {}
        self.resource_value = 100  # Initial balance/value
        self.lock = Lock()
        self.app = Flask(__name__)
        self.crash_mode = crash_mode  # None, 'before_vote', 'after_vote', 'before_commit'
        
        # Setup routes
        self.app.add_url_rule('/prepare', 'prepare', self.prepare, methods=['POST'])
        self.app.add_url_rule('/precommit', 'precommit', self.precommit, methods=['POST'])
        self.app.add_url_rule('/commit', 'commit', self.commit, methods=['POST'])
        self.app.add_url_rule('/abort', 'abort', self.abort, methods=['POST'])
        self.app.add_url_rule('/status', 'status', self.get_status, methods=['GET'])
        
    def log(self, message):
        """Centralized logging"""
        logging.info(f"[Participant {self.node_id}] {message}")
    
    def prepare(self):
        """Handle PREPARE request from coordinator"""
        data = request.json
        tx_id = data['tx_id']
        operation = data['operation']
        value = data['value']
        
        self.log(f"TX{tx_id} Received PREPARE")
        
        # Simulate crash before voting
        if self.crash_mode == 'before_vote':
            self.log(f"TX{tx_id} SIMULATING CRASH BEFORE VOTE")
            time.sleep(100)  # Simulate crash by hanging
        
        # Create transaction record
        tx = Transaction(tx_id, operation, value)
        
        with self.lock:
            # Validate transaction locally
            tx.old_value = self.resource_value
            
            if operation == 'subtract':
                tx.new_value = self.resource_value - value
            elif operation == 'add':
                tx.new_value = self.resource_value + value
            else:
                tx.new_value = value
            
            # Business logic validation
            vote = 'YES'
            if tx.new_value < 0:
                vote = 'NO'
                self.log(f"TX{tx_id} VOTE-NO (insufficient balance: {self.resource_value} - {value} < 0)")
            else:
                tx.state = TransactionState.READY
                self.transactions[tx_id] = tx
                self.log(f"TX{tx_id} VOTE-YES (ready to commit)")
        
        # Simulate crash after voting
        if self.crash_mode == 'after_vote':
            self.log(f"TX{tx_id} SIMULATING CRASH AFTER VOTE")
            time.sleep(100)  # Simulate crash by hanging
        
        return jsonify({"vote": vote})
    
    def precommit(self):
        """Handle PRE-COMMIT request from coordinator (3PC only)"""
        data = request.json
        tx_id = data['tx_id']
        
        self.log(f"TX{tx_id} Received PRE-COMMIT")
        
        with self.lock:
            tx = self.transactions.get(tx_id)
            if not tx:
                self.log(f"TX{tx_id} ERROR: Transaction not found")
                return jsonify({"ack": "NACK"}), 400
            
            tx.state = TransactionState.PRE_COMMITTED
            self.log(f"TX{tx_id} State: PRE_COMMITTED")
        
        return jsonify({"ack": "ACK"})
    
    def commit(self):
        """Handle COMMIT decision from coordinator"""
        data = request.json
        tx_id = data['tx_id']
        
        self.log(f"TX{tx_id} Received COMMIT")
        
        # Simulate crash before commit
        if self.crash_mode == 'before_commit':
            self.log(f"TX{tx_id} SIMULATING CRASH BEFORE COMMIT")
            time.sleep(100)  # Simulate crash by hanging
        
        with self.lock:
            tx = self.transactions.get(tx_id)
            if not tx:
                self.log(f"TX{tx_id} WARNING: Transaction not found (already committed?)")
                return jsonify({"status": "ok"}), 200
            
            # Apply the transaction
            old_val = self.resource_value
            self.resource_value = tx.new_value
            tx.state = TransactionState.COMMITTED
            
            self.log(f"TX{tx_id} COMMITTED (value: {old_val} → {self.resource_value})")
        
        return jsonify({"status": "committed"})
    
    def abort(self):
        """Handle ABORT decision from coordinator"""
        data = request.json
        tx_id = data['tx_id']
        
        self.log(f"TX{tx_id} Received ABORT")
        
        with self.lock:
            tx = self.transactions.get(tx_id)
            if tx:
                tx.state = TransactionState.ABORTED
                self.log(f"TX{tx_id} ABORTED (value unchanged: {self.resource_value})")
            else:
                self.log(f"TX{tx_id} ABORT (transaction not prepared)")
        
        return jsonify({"status": "aborted"})
    
    def get_status(self):
        """Get current participant status"""
        with self.lock:
            tx_states = {tx_id: tx.state.value for tx_id, tx in self.transactions.items()}
            return jsonify({
                "node_id": self.node_id,
                "resource_value": self.resource_value,
                "transactions": tx_states
            })
    
    def run(self):
        """Start the participant server"""
        self.log(f"Starting on port {self.port}")
        self.log(f"Initial resource value: {self.resource_value}")
        if self.crash_mode:
            self.log(f"CRASH MODE: {self.crash_mode}")
        self.app.run(host='0.0.0.0', port=self.port, threaded=True)

def main():
    parser = argparse.ArgumentParser(description='Transaction Participant')
    parser.add_argument('--id', required=True, help='Participant ID')
    parser.add_argument('--port', type=int, required=True, help='Port number')
    parser.add_argument('--crash', choices=['before_vote', 'after_vote', 'before_commit'],
                       help='Simulate crash at specific point')
    
    args = parser.parse_args()
    
    participant = Participant(args.id, args.port, args.crash)
    participant.run()

if __name__ == '__main__':
    main()
