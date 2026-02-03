#!/usr/bin/env python3
"""
Matrix Server Maintenance Script: Purge Remote Images

This script purges remote images/media that are older than 90 days from a Matrix server.
Designed for Synapse homeservers.
"""

import argparse
import asyncio
import logging
import sys
from datetime import datetime, timedelta
from typing import Dict, Any
import json
import aiohttp

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

class MatrixMaintenance:
    def __init__(self, server_url: str, access_token: str):
        """
        Initialize the Matrix maintenance client
        
        Args:
            server_url: The URL of your Matrix server (e.g., https://matrix.example.com)
            access_token: Admin access token for the server
        """
        self.server_url = server_url.rstrip('/')
        self.access_token = access_token
        self.headers = {
            'Authorization': f'Bearer {access_token}',
            'Content-Type': 'application/json'
        }
    
    async def get_server_version(self):
        """Get the version of the Matrix server"""
        url = f"{self.server_url}/_matrix/client/versions"
        async with aiohttp.ClientSession() as session:
            try:
                async with session.get(url) as response:
                    if response.status == 200:
                        data = await response.json()
                        logger.info(f"Server versions: {data['versions']}")
                        return data
                    else:
                        logger.error(f"Failed to get server version: {response.status}")
                        return None
            except Exception as e:
                logger.error(f"Error getting server version: {e}")
                return None
    
    async def purge_old_remote_media(self, days_old: int = 90):
        """
        Purge remote media older than specified days
        
        Args:
            days_old: Number of days old the media should be before purging
        """
        # Calculate the timestamp for the cutoff
        cutoff_time = datetime.now() - timedelta(days=days_old)
        cutoff_timestamp = int(cutoff_time.timestamp() * 1000)  # Convert to milliseconds
        
        logger.info(f"Purging remote media older than {days_old} days ({cutoff_time.strftime('%Y-%m-%d %H:%M:%S')})")
        
        url = f"{self.server_url}/_synapse/admin/v1/purge_remote_media/{cutoff_timestamp}"
        
        async with aiohttp.ClientSession() as session:
            try:
                async with session.post(url, headers=self.headers) as response:
                    if response.status in [200, 204]:
                        logger.info(f"Successfully purged remote media older than {days_old} days")
                        return True
                    else:
                        error_text = await response.text()
                        logger.error(f"Failed to purge remote media: {response.status} - {error_text}")
                        return False
            except Exception as e:
                logger.error(f"Error purging remote media: {e}")
                return False
    
    async def get_media_statistics(self):
        """Get statistics about media on the server"""
        url = f"{self.server_url}/_synapse/admin/v1/statistics/users/monthly_active"
        
        async with aiohttp.ClientSession() as session:
            try:
                async with session.get(url, headers=self.headers) as response:
                    if response.status == 200:
                        data = await response.json()
                        logger.info(f"Monthly active users: {data.get('mau', 'N/A')}")
                        return data
                    else:
                        logger.warning(f"Could not retrieve user statistics: {response.status}")
                        return None
            except Exception as e:
                logger.error(f"Error getting media statistics: {e}")
                return None

async def main():
    parser = argparse.ArgumentParser(description='Matrix Server Maintenance: Purge Old Remote Media')
    parser.add_argument('--server-url', required=True, help='Matrix server URL (e.g., https://matrix.example.com)')
    parser.add_argument('--access-token', required=True, help='Admin access token for the server')
    parser.add_argument('--days-old', type=int, default=90, help='Number of days old for media to be purged (default: 90)')
    parser.add_argument('--dry-run', action='store_true', help='Show what would be purged without actually purging')
    
    args = parser.parse_args()
    
    if args.dry_run:
        logger.info("DRY RUN MODE: Showing what would be purged without actually purging")
        # In a real implementation, we would check what would be affected
        # but for now, we'll just show the cutoff date
        cutoff_time = datetime.now() - timedelta(days=args.days_old)
        logger.info(f"Would purge media older than: {cutoff_time.strftime('%Y-%m-%d %H:%M:%S')}")
        return 0
    
    # Initialize the maintenance client
    client = MatrixMaintenance(args.server_url, args.access_token)
    
    # Check server version first
    version_info = await client.get_server_version()
    if not version_info:
        logger.error("Could not connect to Matrix server. Please check your URL and access token.")
        return 1
    
    # Get current media statistics
    stats = await client.get_media_statistics()
    
    # Purge old remote media
    success = await client.purge_old_remote_media(args.days_old)
    
    if success:
        logger.info("Remote media purge completed successfully")
        return 0
    else:
        logger.error("Remote media purge failed")
        return 1

if __name__ == "__main__":
    exit_code = asyncio.run(main())
    sys.exit(exit_code)