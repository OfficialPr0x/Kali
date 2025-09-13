#!/bin/bash
# PR0X3 Nmap Tool Wrapper
# Provides standardized nmap scanning with output formatting and logging

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Source configuration
source "$PROJECT_ROOT/config.env" 2>/dev/null || true

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Function to run nmap scan with PR0X3 integration
run_nmap_scan() {
    local target="$1"
    local scan_type="${2:-comprehensive}"
    local custom_options="${3:-}"

    if [[ -z "$target" ]]; then
        echo -e "${RED}❌ Error: No target specified for nmap scan${NC}"
        return 1
    fi

    echo -e "${BLUE}🔍 Starting nmap scan on $target${NC}"

    # Determine scan options based on type
    local nmap_options
    case "$scan_type" in
        "quick")
            nmap_options="-T4 -F --version-light"
            ;;
        "comprehensive")
            nmap_options="${NMAP_DEFAULT_OPTIONS:-"-sS -sV -sC -O -T4"}"
            ;;
        "stealth")
            nmap_options="-sS -T2 --spoof-mac 0"
            ;;
        "aggressive")
            nmap_options="-sS -sV -sC -O -T4 -A"
            ;;
        "udp")
            nmap_options="-sU --top-ports 100 -T4"
            ;;
        "vuln")
            nmap_options="-sV --script vuln -T4"
            ;;
        *)
            nmap_options="$custom_options"
            ;;
    esac

    # Add custom options if provided
    [[ -n "$custom_options" && "$scan_type" == "custom" ]] && nmap_options="$custom_options"

    # Create output directory
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local target_clean=$(echo "$target" | tr '/' '_')
    local output_dir="$PROJECT_ROOT/logs/$target_clean"
    mkdir -p "$output_dir"

    local output_file="$output_dir/nmap_${scan_type}_${timestamp}.xml"
    local text_file="$output_dir/nmap_${scan_type}_${timestamp}.txt"
    local grep_file="$output_dir/nmap_${scan_type}_${timestamp}.gnmap"

    echo -e "${YELLOW}📊 Scan Type: $scan_type${NC}"
    echo -e "${YELLOW}🎯 Target: $target${NC}"
    echo -e "${YELLOW}⚙️ Options: $nmap_options${NC}"
    echo -e "${YELLOW}💾 Output: $output_dir${NC}"

    # Execute nmap scan
    echo -e "${GREEN}🚀 Executing nmap scan...${NC}"

    if nmap $nmap_options -oX "$output_file" -oN "$text_file" -oG "$grep_file" "$target"; then
        echo -e "${GREEN}✅ Nmap scan completed successfully${NC}"

        # Parse results
        parse_nmap_results "$text_file" "$target"

        # Return results summary
        echo -e "${BLUE}📋 Results saved to:${NC}"
        echo -e "  XML: $output_file"
        echo -e "  Text: $text_file"
        echo -e "  Grep: $grep_file"

        return 0
    else
        echo -e "${RED}❌ Nmap scan failed${NC}"
        return 1
    fi
}

# Function to parse nmap results and extract key findings
parse_nmap_results() {
    local results_file="$1"
    local target="$2"

    if [[ ! -f "$results_file" ]]; then
        echo -e "${RED}❌ Results file not found: $results_file${NC}"
        return 1
    fi

    echo -e "${BLUE}📊 Scan Results Summary:${NC}"

    # Count open ports
    local open_ports=$(grep -c "/open" "$results_file" 2>/dev/null || echo 0)
    echo -e "${GREEN}🔓 Open Ports: $open_ports${NC}"

    # List open ports
    if [[ $open_ports -gt 0 ]]; then
        echo -e "${YELLOW}📋 Open Services:${NC}"
        grep "/open" "$results_file" | head -10 | while read -r line; do
            echo -e "  $line"
        done

        if [[ $open_ports -gt 10 ]]; then
            echo -e "${YELLOW}  ... and $((open_ports - 10)) more${NC}"
        fi
    fi

    # Check for interesting services
    if grep -qi "http\|www\|web" "$results_file"; then
        echo -e "${GREEN}🌐 Web services detected - consider web scanning${NC}"
    fi

    if grep -qi "ssh" "$results_file"; then
        echo -e "${GREEN}🔐 SSH service detected - potential brute force target${NC}"
    fi

    if grep -qi "smb\|netbios" "$results_file"; then
        echo -e "${GREEN}📁 SMB service detected - consider enum4linux${NC}"
    fi

    if grep -qi "ftp" "$results_file"; then
        echo -e "${GREEN}📤 FTP service detected - check anonymous access${NC}"
    fi

    if grep -qi "rdp\|3389" "$results_file"; then
        echo -e "${GREEN}🖥️ RDP service detected - potential remote access${NC}"
    fi
}

# Function to perform automated port discovery
discover_ports() {
    local target="$1"
    local port_range="${2:-1-65535}"

    echo -e "${BLUE}🔍 Discovering open ports on $target (range: $port_range)${NC}"

    run_nmap_scan "$target" "custom" "-p $port_range --open"
}

# Function to perform service version detection
service_scan() {
    local target="$1"
    local ports="$2"

    if [[ -n "$ports" ]]; then
        echo -e "${BLUE}🔧 Performing service detection on $target ports: $ports${NC}"
        run_nmap_scan "$target" "custom" "-sV -sC -p $ports"
    else
        echo -e "${BLUE}🔧 Performing full service detection on $target${NC}"
        run_nmap_scan "$target" "comprehensive"
    fi
}

# Function to perform OS fingerprinting
os_fingerprint() {
    local target="$1"

    echo -e "${BLUE}🤖 Performing OS fingerprinting on $target${NC}"
    run_nmap_scan "$target" "custom" "-O -sS -T4"
}

# Main execution logic
case "$1" in
    "scan")
        shift
        run_nmap_scan "$@"
        ;;
    "discover")
        shift
        discover_ports "$@"
        ;;
    "service")
        shift
        service_scan "$@"
        ;;
    "os")
        shift
        os_fingerprint "$@"
        ;;
    "quick")
        shift
        run_nmap_scan "$1" "quick"
        ;;
    "stealth")
        shift
        run_nmap_scan "$1" "stealth"
        ;;
    "aggressive")
        shift
        run_nmap_scan "$1" "aggressive"
        ;;
    "udp")
        shift
        run_nmap_scan "$1" "udp"
        ;;
    "vuln")
        shift
        run_nmap_scan "$1" "vuln"
        ;;
    *)
        echo -e "${YELLOW}Usage: $0 <command> [options]${NC}"
        echo -e "${BLUE}Commands:${NC}"
        echo -e "  scan <target> [type]     - Run nmap scan (comprehensive/quick/stealth/aggressive/udp/vuln)"
        echo -e "  discover <target> [range] - Discover open ports"
        echo -e "  service <target> [ports]  - Service version detection"
        echo -e "  os <target>              - OS fingerprinting"
        echo ""
        echo -e "${BLUE}Examples:${NC}"
        echo -e "  $0 scan 192.168.1.1"
        echo -e "  $0 scan example.com quick"
        echo -e "  $0 discover 192.168.1.1 1-1000"
        echo -e "  $0 service 192.168.1.1 80,443,22"
        ;;
esac
