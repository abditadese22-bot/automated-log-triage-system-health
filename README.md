# Automated Log Triage & System Health Tool

A PowerShell-based Windows IT support and troubleshooting tool that performs automated system health checks, network diagnostics, and Windows Event Log triage.

## Overview

This project was built as a practical IT support automation project. It collects important Windows system information and performs several diagnostic checks from a single PowerShell script, helping identify common system and connectivity issues.

## Features

- Displays computer name, current user, and check time

- Checks total, used, and available RAM

- Calculates memory usage and reports health status

- Checks C: drive total, used, and free storage

- Calculates disk utilization and reports health status

- Detects the active network adapter and IPv4 address

- Tests internet connectivity

- Tests DNS resolution

- Reads recent Windows System Event Log errors

- Displays Event IDs and provider names for troubleshooting

- Uses HEALTHY, WARNING, CRITICAL, WORKING, FAILED, and CHECK PERMISSIONS statuses where appropriate

## Technologies Used

- PowerShell

- Windows

- Windows Event Logs

- Git

- GitHub

- Visual Studio Code

## Project Structure

```text

automated-log-triage-system-health/

├── src/

│   └── SystemHealthTriage.ps1

├── LICENSE

└── README.md

```

## How to Run

1. Clone or download this repository.

2. Open PowerShell in the project directory.

3. Run:
hat performs automated system health checks, netwo
Depending on the Windows security configuration, PowerShell execution permissions may need to be adjusted.

## Example Checks

The script performs checks in several areas:
, and Windows Event
- Total RAM

- Available RAM

- RAM utilization

- Health status
ndows IT support 
- Total disk capacity

- Used storage

- Free storage

- Disk utilization

- Health status
leshooting tool that perf
- Active network adapter

- IPv4 address

- Internet connectivity

- DNS resolution
d troubleshooting tool
- Recent Windows System errors

- Event ID

- Provider name

- Timestamp

## Purpose

The goal of this project is to demonstrate practical IT support skills including Windows troubleshooting, PowerShell scripting, system diagnostics, event-log analysis, and basic automation.

## Author
**ABDI TADESE ALEMU**
Built as part of my hands-on IT support and automation portfolio.