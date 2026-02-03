# Matrix Server Maintenance Scripts

A collection of scripts for maintaining Matrix servers, including purging remote images and other system maintenance tasks.

## Scripts Included

### 1. `purge_remote_images.py`

A Python script to purge remote media files that are older than a specified number of days.

#### Features:
- Purges remote media older than 90 days by default (configurable)
- Dry-run mode to see what would be purged without actually purging
- Error handling and logging
- Works with Synapse homeservers

#### Requirements:
- Python 3.7+
- aiohttp library (`pip install aiohttp`)

#### Usage:
```bash
python3 purge_remote_images.py --server-url https://your.matrix.server --access-token YOUR_ADMIN_ACCESS_TOKEN [--days-old 90] [--dry-run]
```

#### Example:
```bash
# Purge media older than 90 days
python3 purge_remote_images.py --server-url https://matrix.example.com --access-token abc123def456

# Dry run to see what would be purged
python3 purge_remote_images.py --server-url https://matrix.example.com --access-token abc123def456 --dry-run
```

### 2. `matrix_maintenance.sh`

A bash script with multiple maintenance functions for Matrix servers.

#### Features:
- Purge old remote media
- Cleanup database entries
- Cleanup local media store
- Database backup
- Cleanup old backups
- Disk usage reporting
- All-in-one maintenance task

#### Requirements:
- Bash shell
- curl
- PostgreSQL client (for database operations)
- Matrix Synapse server running on localhost (configurable)

#### Usage:
```bash
# Make script executable
chmod +x matrix_maintenance.sh

# Run specific task
./matrix_maintenance.sh --access-token YOUR_ADMIN_ACCESS_TOKEN purge-remote-media

# Run with custom days
./matrix_maintenance.sh --access-token YOUR_ADMIN_ACCESS_TOKEN --days 60 cleanup-media

# Run all maintenance tasks
./matrix_maintenance.sh --access-token YOUR_ADMIN_ACCESS_TOKEN all
```

#### Available Tasks:
- `purge-remote-media` - Purge old remote media files
- `cleanup-db` - Clean up database entries
- `cleanup-media` - Clean up local media store
- `cleanup-backups` - Clean up old backup files
- `backup-db` - Create database backup
- `restart` - Restart Matrix Synapse
- `disk-usage` - Check disk usage
- `all` - Run all maintenance tasks

## Configuration

### Access Token

To perform administrative tasks on your Matrix server, you need an admin access token. To generate one:

1. Log in to your Matrix server as an admin user
2. Obtain the access token from your client or via the login API:
```bash
curl -X POST "https://your.matrix.server/_matrix/client/r0/login" \
  -H "Content-Type: application/json" \
  -d '{
    "type": "m.login.password",
    "user": "admin_username",
    "password": "admin_password"
  }'
```

### Server URL

Specify your Matrix server URL in the format `https://your.matrix.server` (without trailing slash).

## Best Practices

1. **Backup First**: Always backup your database before running maintenance scripts
2. **Test in Staging**: Test scripts on a staging environment before running on production
3. **Schedule Regularly**: Set up cron jobs to run maintenance regularly
4. **Monitor Logs**: Check logs after running maintenance scripts
5. **Retention Policy**: Adjust retention days based on your storage capacity and compliance requirements

## Scheduling with Cron

To run maintenance tasks automatically, add entries to your crontab:

```bash
# Edit crontab
sudo crontab -e

# Add these lines:
# Daily at 2 AM: backup database
0 2 * * * /path/to/matrix_maintenance.sh --access-token YOUR_TOKEN backup-db

# Weekly on Sundays at 3 AM: run all maintenance tasks
0 3 * * 0 /path/to/matrix_maintenance.sh --access-token YOUR_TOKEN all

# Daily at 1 AM: purge remote media older than 90 days
0 1 * * * /path/to/matrix_maintenance.sh --access-token YOUR_TOKEN purge-remote-media
```

## Troubleshooting

### Common Issues

1. **Permission Denied**: Run with appropriate permissions or as root for system-level tasks
2. **Invalid Access Token**: Verify your access token has admin privileges
3. **Connection Refused**: Check that your Matrix server is running and accessible
4. **Disk Space Issues**: Monitor disk usage before and after running cleanup tasks

### Logs

All scripts log to `/var/log/matrix-maintenance.log` by default. Check this file for detailed information about operations.

## Security Considerations

1. Store access tokens securely and never commit them to version control
2. Restrict file permissions on scripts containing credentials
3. Use dedicated admin accounts for maintenance tasks
4. Rotate access tokens regularly
5. Limit network access to maintenance scripts

## Contributing

Feel free to submit issues or pull requests to improve these maintenance scripts.