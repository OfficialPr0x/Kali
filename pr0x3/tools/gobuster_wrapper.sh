#!/bin/bash
# PR0X3 Gobuster Tool Wrapper
# Provides standardized directory/file enumeration with PR0X3 integration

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

# Function to run gobuster directory enumeration
run_gobuster_scan() {
    local url="$1"
    local scan_type="${2:-dir}"
    local wordlist="${3:-${DEFAULT_WORDLIST:-"/usr/share/wordlists/dirb/common.txt"}}"
    local extensions="${4:-"php,html,txt,js"}"

    if [[ -z "$url" ]]; then
        echo -e "${RED}❌ Error: No URL specified for gobuster scan${NC}"
        return 1
    fi

    # Ensure URL has protocol
    if [[ ! "$url" =~ ^https?:// ]]; then
        url="http://$url"
    fi

    echo -e "${BLUE}📁 Starting gobuster scan on $url${NC}"

    # Create output directory
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local url_clean=$(echo "$url" | sed 's|https\?://||' | tr '/' '_' | tr '.' '_')
    local output_dir="$PROJECT_ROOT/logs/${url_clean}"
    mkdir -p "$output_dir"

    local output_file="$output_dir/gobuster_${scan_type}_${timestamp}.txt"

    # Build gobuster command based on type
    local gobuster_cmd
    case "$scan_type" in
        "dir")
            gobuster_cmd="gobuster dir -u $url -w $wordlist -x $extensions -t 50 -s 200,301,302,403"
            ;;
        "dns")
            gobuster_cmd="gobuster dns -d $(echo $url | sed 's|https\?://||') -w $wordlist -t 50"
            ;;
        "vhost")
            gobuster_cmd="gobuster vhost -u $url -w $wordlist -t 50"
            ;;
        "s3")
            gobuster_cmd="gobuster s3 -r $url"
            ;;
        *)
            echo -e "${RED}❌ Unsupported scan type: $scan_type${NC}"
            return 1
            ;;
    esac

    echo -e "${YELLOW}📊 Scan Type: $scan_type${NC}"
    echo -e "${YELLOW}🎯 Target: $url${NC}"
    echo -e "${YELLOW}📝 Wordlist: $wordlist${NC}"
    if [[ "$scan_type" == "dir" ]]; then
        echo -e "${YELLOW}🔍 Extensions: $extensions${NC}"
    fi
    echo -e "${YELLOW}💾 Output: $output_file${NC}"

    # Execute gobuster scan
    echo -e "${GREEN}🚀 Executing gobuster scan...${NC}"

    if $gobuster_cmd -o "$output_file"; then
        echo -e "${GREEN}✅ Gobuster scan completed successfully${NC}"

        # Parse results
        parse_gobuster_results "$output_file" "$scan_type"

        # Return results summary
        echo -e "${BLUE}📋 Results saved to: $output_file${NC}"

        return 0
    else
        echo -e "${RED}❌ Gobuster scan failed${NC}"
        return 1
    fi
}

# Function to parse gobuster results and extract key findings
parse_gobuster_results() {
    local results_file="$1"
    local scan_type="$2"

    if [[ ! -f "$results_file" ]]; then
        echo -e "${RED}❌ Results file not found: $results_file${NC}"
        return 1
    fi

    echo -e "${BLUE}📊 Scan Results Summary:${NC}"

    case "$scan_type" in
        "dir")
            # Count discovered paths
            local total_paths=$(wc -l < "$results_file")
            local status_200=$(grep -c "Status: 200" "$results_file" 2>/dev/null || echo 0)
            local status_301=$(grep -c "Status: 301" "$results_file" 2>/dev/null || echo 0)
            local status_302=$(grep -c "Status: 302" "$results_file" 2>/dev/null || echo 0)
            local status_403=$(grep -c "Status: 403" "$results_file" 2>/dev/null || echo 0)

            echo -e "${GREEN}📁 Total Paths Found: $total_paths${NC}"
            echo -e "${GREEN}✅ Status 200 (OK): $status_200${NC}"
            echo -e "${YELLOW}↪️ Status 301 (Redirect): $status_301${NC}"
            echo -e "${YELLOW}↪️ Status 302 (Redirect): $status_302${NC}"
            echo -e "${RED}🚫 Status 403 (Forbidden): $status_403${NC}"

            # Show interesting findings
            if [[ $status_200 -gt 0 ]]; then
                echo -e "${YELLOW}🎯 Interesting Status 200 paths:${NC}"
                grep "Status: 200" "$results_file" | head -5 | while read -r line; do
                    echo -e "  $line"
                done
            fi

            # Check for sensitive directories
            if grep -qi "admin\|login\|config\|backup\|upload\|api\|dashboard\|panel\|wp-admin\|phpmyadmin" "$results_file"; then
                echo -e "${RED}⚠️ Sensitive directories found - recommend manual review${NC}"
            fi
            ;;

        "dns")
            local subdomains_found=$(wc -l < "$results_file")
            echo -e "${GREEN}🌐 Subdomains Found: $subdomains_found${NC}"

            if [[ $subdomains_found -gt 0 ]]; then
                echo -e "${YELLOW}📋 Discovered subdomains:${NC}"
                head -10 "$results_file" | while read -r line; do
                    echo -e "  $line"
                done
            fi
            ;;

        "vhost")
            local vhosts_found=$(wc -l < "$results_file")
            echo -e "${GREEN}🏢 Virtual Hosts Found: $vhosts_found${NC}"

            if [[ $vhosts_found -gt 0 ]]; then
                echo -e "${YELLOW}📋 Discovered virtual hosts:${NC}"
                head -10 "$results_file" | while read -r line; do
                    echo -e "  $line"
                done
            fi
            ;;
    esac
}

# Function for comprehensive web enumeration
web_enum() {
    local url="$1"
    local aggressive="${2:-false}"

    if [[ -z "$url" ]]; then
        echo -e "${RED}❌ Error: No URL specified for web enumeration${NC}"
        return 1
    fi

    echo -e "${BLUE}🌐 Starting comprehensive web enumeration on $url${NC}"

    # Directory enumeration
    echo -e "${YELLOW}📁 Phase 1: Directory enumeration${NC}"
    run_gobuster_scan "$url" "dir"

    if [[ "$aggressive" == "true" ]]; then
        # Try different wordlists for aggressive scanning
        local wordlists=(
            "/usr/share/wordlists/dirbuster/directory-list-2.3-medium.txt"
            "/usr/share/wordlists/dirb/big.txt"
            "/usr/share/seclists/Discovery/Web-Content/common.txt"
        )

        for wordlist in "${wordlists[@]}"; do
            if [[ -f "$wordlist" ]]; then
                echo -e "${YELLOW}📁 Aggressive scan with $wordlist${NC}"
                run_gobuster_scan "$url" "dir" "$wordlist"
            fi
        done
    fi

    # Virtual host enumeration if HTTPS
    if [[ "$url" =~ ^https:// ]]; then
        echo -e "${YELLOW}🏢 Phase 2: Virtual host enumeration${NC}"
        run_gobuster_scan "$url" "vhost" "/usr/share/seclists/Discovery/DNS/subdomains-top1million-5000.txt"
    fi

    echo -e "${GREEN}✅ Web enumeration completed${NC}"
}

# Main execution logic
case "$1" in
    "dir")
        shift
        run_gobuster_scan "$1" "dir" "$2" "$3"
        ;;
    "dns")
        shift
        run_gobuster_scan "$1" "dns" "$2"
        ;;
    "vhost")
        shift
        run_gobuster_scan "$1" "vhost" "$2"
        ;;
    "s3")
        shift
        run_gobuster_scan "$1" "s3"
        ;;
    "enum")
        shift
        web_enum "$@"
        ;;
    *)
        echo -e "${YELLOW}Usage: $0 <command> [options]${NC}"
        echo -e "${BLUE}Commands:${NC}"
        echo -e "  dir <url> [wordlist] [extensions]  - Directory enumeration"
        echo -e "  dns <domain> [wordlist]            - DNS subdomain enumeration"
        echo -e "  vhost <url> [wordlist]             - Virtual host enumeration"
        echo -e "  s3 <bucket>                        - AWS S3 bucket enumeration"
        echo -e "  enum <url> [aggressive]            - Comprehensive web enumeration"
        echo ""
        echo -e "${BLUE}Examples:${NC}"
        echo -e "  $0 dir http://example.com"
        echo -e "  $0 dir https://example.com /usr/share/wordlists/dirb/big.txt php,html,asp"
        echo -e "  $0 dns example.com"
        echo -e "  $0 enum http://example.com true"
        ;;
esac
