# PRD: Network Port Scanner CLI

## Introduction

A Python CLI tool that automatically detects the network environment, discovers all active subnets across all network interfaces, and performs a port scan on every discovered host. For each open port found, the tool reports the associated service/protocol name. The tool is built with `uv` as the package manager and uses multi-threaded scanning for performance. This is an educational/learning tool for understanding network topology.

## Goals

- Auto-detect all network interfaces and their subnets
- Discover active hosts on each subnet via ping sweep or ARP
- Scan ports 1-49151 on each discovered host
- Identify the service/protocol name for each open port (e.g., port 22 → SSH, port 80 → HTTP)
- Display results as a formatted table in the terminal
- Export results to JSON for further analysis
- Provide a clean CLI experience with progress feedback
- Use `uv` for project and dependency management

## User Stories

### US-001: Project setup with uv
**Description:** As a developer, I need the project scaffolded with `uv` so that dependencies are managed correctly and the CLI is installable.

**Acceptance Criteria:**
- [ ] `pyproject.toml` configured with project metadata and dependencies
- [ ] CLI entry point defined (e.g., `netscanner` command)
- [ ] `uv sync` installs all dependencies successfully
- [ ] Running `uv run netscanner --help` shows usage information
- [ ] Typecheck/lint passes

### US-002: Auto-detect network interfaces and subnets
**Description:** As a user, I want the tool to automatically find all my network interfaces and their subnets so I don't have to configure anything manually.

**Acceptance Criteria:**
- [ ] Detects all active network interfaces (e.g., eth0, wlan0, etc.)
- [ ] Extracts IP address and subnet mask for each interface
- [ ] Calculates the CIDR notation for each subnet (e.g., 192.168.1.0/24)
- [ ] Excludes loopback (127.0.0.1) and link-local (169.254.x.x) interfaces
- [ ] Displays discovered interfaces and subnets before scanning
- [ ] Works on Windows and Linux

### US-003: Host discovery via ping sweep
**Description:** As a user, I want the tool to find all active hosts on each subnet so I only scan real devices.

**Acceptance Criteria:**
- [ ] Sends ICMP ping (or TCP SYN fallback) to each IP in the subnet
- [ ] Uses thread pool for concurrent host discovery
- [ ] Reports number of active hosts found per subnet
- [ ] Shows progress indicator during discovery
- [ ] Timeout configurable via CLI flag (default 1 second)
- [ ] Skips broadcast and network addresses

### US-004: Multi-threaded port scanning
**Description:** As a user, I want ports scanned quickly using multiple threads so I don't wait forever.

**Acceptance Criteria:**
- [ ] Scans TCP ports 1-49151 on each discovered host
- [ ] Uses `concurrent.futures.ThreadPoolExecutor` for parallel scanning
- [ ] Number of threads configurable via CLI flag (default: 100)
- [ ] Connection timeout configurable via CLI flag (default: 0.5 seconds)
- [ ] Shows progress bar during scanning (per host)
- [ ] Handles connection refused, timeout, and unreachable gracefully

### US-005: Service/protocol identification
**Description:** As a user, I want to see what service runs on each open port so I understand what's exposed on my network.

**Acceptance Criteria:**
- [ ] Maps open ports to known service names (e.g., 22→SSH, 80→HTTP, 443→HTTPS, 3306→MySQL)
- [ ] Uses Python's `socket.getservbyport()` as primary lookup
- [ ] Falls back to a built-in dictionary for common ports not in the OS database
- [ ] Displays "unknown" for unrecognized ports

### US-006: Pretty terminal output
**Description:** As a user, I want results displayed as a clear, readable table in the terminal.

**Acceptance Criteria:**
- [ ] Summary table per host showing: IP, hostname (if resolvable), open ports count
- [ ] Detailed table per host showing: port number, protocol (TCP), service name, state (open)
- [ ] Subnet header grouping hosts by their network
- [ ] Color coding: green for common services, yellow for unusual ports, red for potentially risky services
- [ ] Final summary with total hosts scanned, total open ports found

### US-007: JSON export
**Description:** As a user, I want to export scan results to JSON so I can process them with other tools.

**Acceptance Criteria:**
- [ ] `--output` or `-o` flag specifies output JSON file path
- [ ] JSON structure includes: scan metadata (timestamp, duration), subnets scanned, per-host results
- [ ] Each host entry contains: IP, hostname, list of open ports with service names
- [ ] File written only after scan completes
- [ ] Pretty-printed JSON (indented)

### US-008: CLI interface with arguments
**Description:** As a user, I want clear CLI flags to control scan behavior.

**Acceptance Criteria:**
- [ ] `netscanner scan` — runs full auto-detect + scan
- [ ] `netscanner scan --ports 1-1024` — custom port range
- [ ] `netscanner scan --threads 200` — set thread count
- [ ] `netscanner scan --timeout 1.0` — set connection timeout
- [ ] `netscanner scan -o results.json` — export to JSON
- [ ] `netscanner info` — show detected interfaces/subnets without scanning
- [ ] `--help` on each subcommand explains options clearly
- [ ] Uses `click` or `typer` for CLI framework

## Functional Requirements

- FR-1: The tool must detect all active non-loopback, non-link-local network interfaces using `netifaces` or `psutil`
- FR-2: For each interface, the tool must calculate the subnet range in CIDR notation
- FR-3: The tool must perform a concurrent ping sweep on each subnet to identify active hosts
- FR-4: The tool must scan TCP ports 1-49151 on each active host using `socket.connect_ex()`
- FR-5: Port scanning must use `concurrent.futures.ThreadPoolExecutor` with configurable thread count
- FR-6: Each open port must be mapped to its service name via `socket.getservbyport()` with a fallback dictionary
- FR-7: Results must be displayed as formatted tables in the terminal using `rich` library
- FR-8: Results must be exportable to JSON via `--output` flag
- FR-9: The CLI must be built with `typer` or `click` and expose `scan` and `info` subcommands
- FR-10: Progress bars must be shown during host discovery and port scanning phases
- FR-11: The tool must handle keyboard interrupt (Ctrl+C) gracefully, printing partial results
- FR-12: The tool must run with standard user privileges (no root/admin required for TCP connect scan)

## Non-Goals

- No UDP port scanning (TCP only)
- No OS fingerprinting or version detection
- No vulnerability assessment or CVE lookup
- No continuous monitoring or daemon mode
- No GUI or web interface
- No packet crafting or raw socket scanning (SYN scan)
- No remote network scanning (only locally connected networks)

## Technical Considerations

- **Package manager:** `uv` for project management, dependency resolution, and virtual environment
- **Key dependencies:** `rich` (terminal UI), `typer` (CLI), `psutil` (network interfaces)
- **Port scanning method:** TCP connect scan via `socket.connect_ex()` — works without elevated privileges
- **Concurrency:** `concurrent.futures.ThreadPoolExecutor` — one pool for host discovery, one for port scanning
- **Cross-platform:** Must work on Windows and Linux; use `psutil` for interface detection (more portable than `netifaces`)
- **Performance:** Scanning 49151 ports × N hosts is intensive; default to 100 threads, allow user to tune

## Success Metrics

- Tool correctly identifies all active network interfaces and subnets
- Host discovery finds all responding devices on the subnet
- Open ports are detected with correct service name mapping
- Full subnet scan of /24 network completes in reasonable time with default settings
- JSON export contains all scan data and is valid JSON

## Open Questions

- Should the tool support IPv6 scanning in addition to IPv4?
- Should there be a "quick scan" mode that only checks the top 100 most common ports?
- Should results be cached to allow comparing scans over time?
