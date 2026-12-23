#!/usr/bin/env bash
# Runs one command on the server through AWS Systems Manager and shows its output.
set -euo pipefail
PARAMS=$(jq -n --arg c "$1" '{commands: [$c]}')
ID=$(aws ssm send-command --instance-ids "$INSTANCE_ID" \
  --document-name AWS-RunShellScript --parameters "$PARAMS" \
  --query Command.CommandId --output text)
aws ssm wait command-executed --command-id "$ID" --instance-id "$INSTANCE_ID" || true
RESULT=$(aws ssm get-command-invocation --command-id "$ID" --instance-id "$INSTANCE_ID" --output json)
echo "$RESULT" | jq -r '.StandardOutputContent, .StandardErrorContent'
STATUS=$(echo "$RESULT" | jq -r .Status)
echo "Server command status: $STATUS"
[ "$STATUS" = "Success" ]
