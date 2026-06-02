#!/bin/bash

echo "Waiting for MySQL containers to start..."
sleep 15

echo "Getting Master status..."
MASTER_STATUS=$(docker exec mysql-master mysql -uroot -proot -e "SHOW MASTER STATUS\G")
FILE=$(echo "$MASTER_STATUS" | grep File | awk '{print $2}')
POSITION=$(echo "$MASTER_STATUS" | grep Position | awk '{print $2}')

echo "Master File: $FILE"
echo "Master Position: $POSITION"

if [ -z "$FILE" ] || [ -z "$POSITION" ]; then
  echo "Failed to get master status. Ensure master is running."
  exit 1
fi

echo "Configuring Replica 1..."
docker exec mysql-replica-1 mysql -uroot -proot -e "
  STOP REPLICA;
  CHANGE REPLICATION SOURCE TO
    SOURCE_HOST='mysql-master',
    SOURCE_USER='repl_user',
    SOURCE_PASSWORD='repl_password',
    SOURCE_LOG_FILE='$FILE',
    SOURCE_LOG_POS=$POSITION,
    GET_SOURCE_PUBLIC_KEY=1;
  START REPLICA;
"

echo "Configuring Replica 2..."
docker exec mysql-replica-2 mysql -uroot -proot -e "
  STOP REPLICA;
  CHANGE REPLICATION SOURCE TO
    SOURCE_HOST='mysql-master',
    SOURCE_USER='repl_user',
    SOURCE_PASSWORD='repl_password',
    SOURCE_LOG_FILE='$FILE',
    SOURCE_LOG_POS=$POSITION,
    GET_SOURCE_PUBLIC_KEY=1;
  START REPLICA;
"

echo "Replication setup complete! Check status with: docker exec mysql-replica-1 mysql -uroot -proot -e 'SHOW REPLICA STATUS\G'"
