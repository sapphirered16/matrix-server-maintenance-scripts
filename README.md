# Matrix Server Maintenance Scripts

A collection of scripts for maintaining Matrix servers, including purging remote images and other system maintenance tasks.

## Overview

These scripts are designed to help administrators maintain their Matrix Synapse servers by performing common maintenance tasks such as:

- Purging old remote media files (images, videos, documents) that are older than a specified number of days
- Cleaning up database entries
- Managing media store storage
- Creating backups
- General system maintenance

## Prerequisites

Before using these scripts, you'll need:

1. Administrative access to your Matrix Synapse server
2. An admin access token for API operations
3. Appropriate permissions to run system-level commands (for some scripts)

## Installation

Clone this repository to your Matrix server:

```bash
git clone https://github.com/sapphirered16/matrix-server-maintenance-scripts.git
cd matrix-server-maintenance-scripts
```

## Scripts

### 1. purge_remote_images.py

A Python script that purges remote media files older than a specified number of days.

#### Usage

```bash
python3 purge_remote_images.py --server-url https://your-matrix-server.com --access-token YOUR_ACCESS_TOKEN [--days-old 90] [--dry-run]
```

#### Options

- `--server-url`: Your Matrix server URL (required)
- `--access-token`: Admin access token for the server (required)
- `--days-old`: Number of days old for media to be purged (default: 90)
- `--dry-run`: Show what would be purged without actually purging

#### Requirements

- Python 3.7+
- `aiohttp` library (`pip install aiohttp`)

### 2. matrix_maintenance.sh

A bash script containing various maintenance tasks for Matrix servers.

#### Usage

```bash
sudo ./matrix_maintenance.sh --access-token YOUR_ACCESS_TOKEN [TASK]
```

#### Tasks

- `purge-remote-media`: Purge old remote media files
- `cleanup-db`: Clean up database entries
- `cleanup-media`: Clean up local media store
- `cleanup-backups`: Clean up old backup files
- `backup-db`: Create database backup
- `restart`: Restart Matrix Synapse
- `disk-usage`: Check disk usage
- `all`: Run all maintenance tasks

#### Options

- `-s, --server-url`: Matrix server URL (default: http://localhost:8008)
- `-t, --access-token`: Admin access token (required for some tasks)
- `-d, --days`: Days for retention (default: 90)

## Configuration

Both scripts have default retention periods (90 days) that can be customized. You may need to adjust paths and settings based on your specific Matrix installation.

## Security Considerations

- Store your access tokens securely and limit access to these scripts
- Run the scripts with the minimum required privileges
- Review the scripts before running them in production
- Consider running in dry-run mode first to see what would be affected

## Troubleshooting

### Access Token Issues

If you encounter authorization errors, verify that:

1. Your access token is correct
2. The user associated with the token has admin privileges
3. The homeserver.yaml has the correct admin user configuration

### Permission Issues

Some operations require specific permissions. Make sure your admin user is properly configured in the homeserver.yaml file.

### Network Issues

Ensure the script can reach your Matrix server API endpoints.

## Contributing

Feel free to submit issues and enhancement requests. Pull requests are also welcome.

## License

This project is released under the MIT License.