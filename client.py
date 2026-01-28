#!/usr/bin/env python3
"""
Transaction Client
Used to initiate transactions with the coordinator
"""

import requests
import argparse
import time
import sys

def start_transaction(coordinator_url, tx_id, operation, value, protocol='2PC'):
    """Start a new transaction"""
    print(f"\n{'='*60}")
    print(f"Starting Transaction: TX{tx_id}")
    print(f"Protocol: {protocol}")
    print(f"Operation: {operation} {value}")
    print(f"{'='*60}\n")
    
    try:
        response = requests.post(
            f"{coordinator_url}/transaction",
            json={
                'tx_id': tx_id,
                'operation': operation,
                'value': value,
                'protocol': protocol
            },
            timeout=30
        )
        
        result = response.json()
        print(f"✓ Transaction initiated: {result}")
        
        # Wait a bit for transaction to complete
        time.sleep(2)
        
        # Check status
        status_response = requests.get(f"{coordinator_url}/status/{tx_id}")
        status = status_response.json()
        print(f"\n{'='*60}")
        print(f"Final Status: {status['state']}")
        print(f"Votes: {status.get('votes', {})}")
        print(f"{'='*60}\n")
        
    except Exception as e:
        print(f"✗ Error: {e}")
        sys.exit(1)

def check_participant_status(participant_urls):
    """Check the status of all participants"""
    print(f"\n{'='*60}")
    print("PARTICIPANT STATUS CHECK")
    print(f"{'='*60}")
    
    for name, url in participant_urls.items():
        try:
            response = requests.get(f"{url}/status", timeout=5)
            status = response.json()
            print(f"\n{name}:")
            print(f"  Resource Value: {status['resource_value']}")
            print(f"  Transactions: {status['transactions']}")
        except Exception as e:
            print(f"\n{name}: ERROR - {e}")
    
    print(f"\n{'='*60}\n")

def main():
    parser = argparse.ArgumentParser(description='Transaction Client')
    parser.add_argument('--coordinator', required=True, help='Coordinator URL (e.g., http://ip:8000)')
    parser.add_argument('--tx-id', required=True, help='Transaction ID')
    parser.add_argument('--operation', required=True, 
                       choices=['subtract', 'add', 'set'],
                       help='Operation type')
    parser.add_argument('--value', type=int, required=True, help='Value for operation')
    parser.add_argument('--protocol', default='2PC', choices=['2PC', '3PC'],
                       help='Protocol to use (default: 2PC)')
    parser.add_argument('--check-participants', help='Comma-separated participant URLs to check status')
    
    args = parser.parse_args()
    
    # Check participant status before transaction (if provided)
    if args.check_participants:
        participant_urls = {}
        for i, url in enumerate(args.check_participants.split(',')):
            participant_urls[f"Participant {chr(66+i)}"] = url.strip()
        
        print("\n=== BEFORE TRANSACTION ===")
        check_participant_status(participant_urls)
    
    # Start transaction
    start_transaction(
        args.coordinator,
        args.tx_id,
        args.operation,
        args.value,
        args.protocol
    )
    
    # Check participant status after transaction (if provided)
    if args.check_participants:
        print("\n=== AFTER TRANSACTION ===")
        check_participant_status(participant_urls)

if __name__ == '__main__':
    main()
