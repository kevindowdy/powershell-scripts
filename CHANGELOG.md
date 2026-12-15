# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.12.0] - 2026-12-15

### Added
- `start-token-refresh.ps1` to run token-generator's `refresh_token.py` for `insight`, with logging to `FIG_App_Logs` and documented exit codes (passes through 0-4, adds 10 missing dependency, 11 launch failure)
- README section with the `schtasks` command to refresh the Insight session every 3 hours, and the multi-day test plan

## [0.11.0] - 2026-12-02

### Added
- README `schtasks` entry for `saltminer-bot`, daily at 3 AM

### Changed
- `servicenow-bot` schedule moved from 4 AM to 1 AM (README)

## [0.10.0] - 2026-12-02

### Added
- `start-mfa-tracking-bot.ps1` to run the `mfa-tracking-bot` automation
- README section with the `schtasks` command to schedule `mfa-tracking-bot` daily at 6 AM

### Changed
- `servicenow-bot` to `1.3.0`
- `saltminer-bot` to `3.2.0`
- `mfa-tracking-bot` to `1.2.0`

## [0.9.0] - 2026-11-28

### Changed
- `servicenow-bot` to `1.2.0`
- `saltminer-bot` to `3.1.0`

## [0.8.0] - 2026-11-02

### Changed
- `servicenow-bot` to `1.1.0`

## [0.7.1] - 2026-11-02

### Changed
- `start-servicenow-bot.ps1` to run the `servicenow-bot-v1.0.1` automation

## [0.7.0] - 2026-11-02

### Added
- `start-servicenow-bot.ps1` to run the `servicenow-bot` automation

## [0.6.0] - 2026-10-06

### Changed
- `start-saltminer-data-pipeline.ps1` to use `3.0.0`
- CHANGELOG formating

## 0.5.0 - 2026-10-06

### Changed
- `start-saltminer-data-pipeline.ps1` to v2.1.0
- `start-session-login.ps1` to run uiath bot with login + keep-alive


## 0.4.2 - 2026-10-05

### Fixed
- Automation name in `start-session-login.ps1`
- `start-issues-and-maps-flow.ps1` 0.2.0 version

## 0.4.1 - 2026-10-01

### Added
- `start-session-login.ps1` wrapper to run Archer `login_setup.py` at log on; README schtasks ONLOGON example

## 0.3.1 - 2026-09-30

### Added
- Log forwarder script + rename saltminer data pipeline

## 0.2.1 - 2026-09-30

### Fixed
- Command example in README to use env vars instead of hardcoded user profile path

## 0.2.0 - 2026-09-30

### Added
- Start Issues and MAPs flow batch file

## 0.1.0 - 2026-09-26

### Added
- Start P0 vulnerabilty management pipeline batch file
- Start Saltminer data pipeline batch file
- Instructions for creating, running, viewing and deleting scheduled tasks in README

## 0.0.1 - 2026-09-24

### Added

- Initial project template: source layout, test scaffolding, CI-CD
  workflows, and contributor documentation.

