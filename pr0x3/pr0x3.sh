#!/bin/bash
# PR0X3.sh - Fully Autonomous AI-Powered Pentesting Agent
# PR0X's Ultimate Autonomous Ethical Hacking Suite

set -euo pipefail

# ==================== CONFIGURATION ====================
VERSION="3.0"
SESSION_ID="pr0x3_$(date +%Y%m%d_%H%M%S)"
BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$BASE_DIR/logs"
REPORTS_DIR="$BASE_DIR/reports"
STATE_DIR="$BASE_DIR/state"
PAYLOADS_DIR="$BASE_DIR/payloads"
RESULTS_DIR="$BASE_DIR/results"
CONFIG_FILE="$BASE_DIR/config.env"
STATE_FILE="$STATE_DIR/.pr0x_state.json"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
BOLD='\033[1m'
NC='\033[0m'

# Global Variables
COMMAND_COUNTER=0
CURRENT_TARGET=""
CURRENT_PHASE="reconnaissance"
LHOST=""
LPORT="4444"
AUTO_EXECUTE="false"
DEBUG_MODE="false"
STREAMING_MODE="true"
AI_PROVIDER="deepseek"
SESSION_MEMORY=()
TOOL_OUTPUTS=()
DISCOVERED_TARGETS=()
CREDENTIALS_FOUND=()
VULNERABILITIES_FOUND=()

# API Configuration
DEEPSEEK_API_KEY="sk-6f4185521af94d2f984e20167c46a350"
API_ENDPOINT="https://api.deepseek.com/chat/completions"

# ==================== ASCII BRANDING ====================
show_banner() {
    clear
    echo -e "${PURPLE}${BOLD}"
    cat << "EOF"
╔══════════════════════════════════════════════════════════════════════════════╗
║                                                                              ║
║    ██████╗ ██████╗  ██████╗ ██╗  ██╗     ██████╗                              ║
║    ██╔══██╗██╔══██╗██╔═══██╗╚██╗██╔╝    ╚════██╗                             ║
║    ██████╔╝██████╔╝██║   ██║ ╚███╔╝      █████╔╝                             ║
║    ██╔═══╝ ██╔══██╗██║   ██║ ██╔██╗     ██╔═══╝                              ║
║    ██║     ██║  ██║╚██████╔╝██╔╝ ██╗    ███████╗                             ║
║    ╚═╝     ╚═╝  ╚═╝ ╚═════╝ ╚═╝  ╚═╝    ╚══════╝                             ║
║                                                                              ║
║                     🤖 AUTONOMOUS AI PENTESTING AGENT 🤖                      ║
║                         DeepSeek-Powered Attack Vector                        ║
║                        Planning & Tactical Execution                          ║
║                                                                              ║
╠══════════════════════════════════════════════════════════════════════════════╣
║  🔄 ALWAYS-ON NLP INTERPRETER  🧠 DEEPSEEK PLANNING ENGINE                   ║
║  📜 VECTOR PLANNING & EXECUTION 🎯 AUTONOMOUS COMMAND CHAIN                  ║
║  💾 PERSISTENT MEMORY TRACKING 📊 REAL-TIME REPORTING                        ║
║  🛡️ ETHICAL COMMAND GATING    ⚡ STREAMING AI RESPONSES                       ║
╚══════════════════════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
    echo -e "${CYAN}🆔 Session: ${WHITE}$SESSION_ID${NC}"
    echo -e "${CYAN}📁 Workspace: ${WHITE}$BASE_DIR${NC}"
    echo -e "${CYAN}🎯 Target: ${WHITE}${CURRENT_TARGET:-'Not Set'}${NC}"
    echo -e "${CYAN}🔄 Phase: ${WHITE}$CURRENT_PHASE${NC}"
    echo -e "${CYAN}⏰ Started: ${WHITE}$(date)${NC}"
    echo ""
    echo -e "${YELLOW}${BOLD}═══════════════════════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}🚀 Ready for autonomous pentesting! Give natural commands like:${NC}"
    echo -e "${BLUE}💡 'hack example.com', 'scan for vulnerabilities', 'exploit web app'${NC}"
    echo -e "${YELLOW}${BOLD}═══════════════════════════════════════════════════════════════════════════════${NC}"
    echo ""
}

# ==================== ENVIRONMENT SETUP ====================
setup_environment() {
    # Create directory structure (should already exist, but ensure)
    mkdir -p "$LOG_DIR" "$REPORTS_DIR" "$STATE_DIR" "$PAYLOADS_DIR" "$RESULTS_DIR"
    mkdir -p "$RESULTS_DIR/recon" "$RESULTS_DIR/enum" "$RESULTS_DIR/vuln" "$RESULTS_DIR/exploit"
    mkdir -p "$RESULTS_DIR/post_exploit" "$RESULTS_DIR/network" "$RESULTS_DIR/web"

    # Get local IP
    LHOST=$(hostname -I 2>/dev/null | awk '{print $1}' || echo "127.0.0.1")

    # Initialize state if needed
    if [[ ! -f "$STATE_FILE" ]]; then
        initialize_state
    fi

    # Load configuration
    if [[ -f "$CONFIG_FILE" ]]; then
        source "$CONFIG_FILE"
    fi

    # Initialize session memory
    initialize_memory

    log "INFO" "PR0X3 Autonomous AI Pentesting Agent initialized"
}

initialize_state() {
    cat > "$STATE_FILE" << EOF
{
    "session_id": "$SESSION_ID",
    "start_time": "$(date -Iseconds)",
    "current_target": "",
    "current_phase": "$CURRENT_PHASE",
    "lhost": "$LHOST",
    "lport": "$LPORT",
    "auto_execute": "$AUTO_EXECUTE",
    "discovered_targets": [],
    "credentials_found": [],
    "vulnerabilities_found": [],
    "tools_executed": [],
    "session_memory": [],
    "command_history": []
}
EOF
}

initialize_memory() {
    SESSION_MEMORY+=("Session started at $(date)")
    SESSION_MEMORY+=("Agent initialized with DeepSeek integration")
    SESSION_MEMORY+=("Current phase: reconnaissance")
}

# ==================== LOGGING SYSTEM ====================
log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local log_file="$LOG_DIR/session_$(date +%Y%m%d).log"

    echo "[$timestamp][$level] $message" >> "$log_file"

    if [[ "${VERBOSE_MODE:-true}" == "true" ]]; then
        case $level in
            "ERROR") echo -e "${RED}[ERROR]${NC} $message" ;;
            "WARN") echo -e "${YELLOW}[WARN]${NC} $message" ;;
            "SUCCESS") echo -e "${GREEN}[SUCCESS]${NC} $message" ;;
            *) echo -e "${BLUE}[INFO]${NC} $message" ;;
        esac
    fi
}

log_command() {
    local command="$1"
    local output="$2"
    local exit_code="$3"
    local tool_name="$4"

    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local log_file="$LOG_DIR/commands_$(date +%Y%m%d).log"

    cat >> "$log_file" << EOF

╔═══════════ COMMAND EXECUTION ═══════════╗
│ Time: $timestamp
│ Tool: $tool_name
│ Command: $command
│ Exit Code: $exit_code
│ Phase: $CURRENT_PHASE
│ Target: $CURRENT_TARGET
╠═════════════ OUTPUT ═════════════════════╣
$output
╚══════════════════════════════════════════╝

EOF

    # Update state with command history
    update_state ".command_history += [{\"timestamp\": \"$timestamp\", \"command\": \"$command\", \"tool\": \"$tool_name\", \"exit_code\": $exit_code, \"phase\": \"$CURRENT_PHASE\"}]"
}

# ==================== STATE MANAGEMENT ====================
update_state() {
    local jq_filter="$1"
    local temp_file=$(mktemp)

    if command -v jq &> /dev/null && [[ -f "$STATE_FILE" ]]; then
        jq "$jq_filter" "$STATE_FILE" > "$temp_file" && mv "$temp_file" "$STATE_FILE"
    else
        # Fallback if jq not available
        echo -e "${YELLOW}⚠️ jq not available for state management${NC}"
    fi
}

get_state_value() {
    local key="$1"
    if command -v jq &> /dev/null && [[ -f "$STATE_FILE" ]]; then
        jq -r "$key" "$STATE_FILE" 2>/dev/null || echo ""
    else
        echo ""
    fi
}

# ==================== DEEPSEEK INTEGRATION ====================
call_deepseek_api() {
    local user_input="$1"
    local system_prompt="$2"
    local model="${3:-deepseek-chat}"

    if [[ -z "${DEEPSEEK_API_KEY:-}" ]]; then
        echo -e "${YELLOW}🔑 DeepSeek API key not configured${NC}"
        return 1
    fi

    # Clean and escape content for JSON
    clean_json_content() {
        local content="$1"
        echo "$content" | tr -d '\000-\037' | sed 's/\\/\\\\/g' | sed 's/"/\\"/g' | sed 's/\n/\\n/g' | sed 's/\r/\\r/g' | sed 's/\t/\\t/g'
    }

    local clean_system_prompt=$(clean_json_content "$system_prompt")
    local clean_user_input=$(clean_json_content "$user_input")

    local messages_json
    if command -v jq &> /dev/null; then
        messages_json=$(jq -n \
            --arg sys_content "$clean_system_prompt" \
            --arg user_content "$clean_user_input" \
            '[{"role": "system", "content": $sys_content}, {"role": "user", "content": $user_content}]')
    else
        # Fallback JSON creation
        messages_json='[{"role": "system", "content": "'"$clean_system_prompt"'"}, {"role": "user", "content": "'"$clean_user_input"'"}]'
    fi

    local response
    local curl_exit_code
    local http_status
    local response_body

    # Use a temporary file to capture the response
    local temp_file=$(mktemp)

    response=$(curl -s --max-time 30 \
        -H "Authorization: Bearer ${DEEPSEEK_API_KEY}" \
        -H "Content-Type: application/json" \
        -H "Accept: application/json" \
        -d "{
            \"model\": \"$model\",
            \"messages\": $messages_json,
            \"temperature\": 0.1,
            \"max_tokens\": 2000,
            \"stream\": false
        }" \
        -w "\nHTTPSTATUS:%{http_code}|SIZE:%{size_download}|TIME:%{time_total}" \
        -D "$temp_file" \
        "${API_ENDPOINT}" 2>&1)

    curl_exit_code=$?

    # Extract metrics from curl output (last line)
    local metrics_line=$(echo "$response" | tail -n1)
    http_status=$(echo "$metrics_line" | grep -o "HTTPSTATUS:[0-9]*" | cut -d':' -f2)
    local download_size=$(echo "$metrics_line" | grep -o "SIZE:[0-9]*" | cut -d':' -f2)
    local response_time=$(echo "$metrics_line" | grep -o "TIME:[0-9.]*" | cut -d':' -f2)

    # Get the actual response body (everything except the last line with metrics)
    response_body=$(echo "$response" | head -n -1)

    # Clean up temp file
    rm -f "$temp_file"

    if [[ $curl_exit_code -ne 0 ]]; then
        echo -e "${RED}❌ Network error (curl exit code: $curl_exit_code)${NC}"
        return 1
    fi

    if [[ "$http_status" != "200" ]]; then
        echo -e "${RED}❌ HTTP error: ${http_status:-'Unknown'}${NC}"
        return 1
    fi

    if [[ -z "$response_body" || "$download_size" == "0" ]]; then
        echo -e "${RED}❌ Empty response from API${NC}"
        return 1
    fi

    # Check for API errors
    if echo "$response_body" | grep -q '"error"' 2>/dev/null; then
        local error_msg=$(echo "$response_body" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)
        echo -e "${RED}❌ API Error: $error_msg${NC}"
        return 1
    fi

    # Extract the actual content
    local content
    if command -v jq &> /dev/null; then
        content=$(echo "$response_body" | jq -r '.choices[0].message.content' 2>/dev/null)
    else
        # Fallback parsing
        content=$(echo "$response_body" | grep -o '"content":"[^"]*"' | cut -d'"' -f4 | sed 's/\\n/\n/g; s/\\"/"/g')
    fi

    if [[ $? -eq 0 && -n "$content" && "$content" != "null" ]]; then
        echo "$content"
        return 0
    else
        echo -e "${RED}❌ Failed to parse API response${NC}"
        return 1
    fi
}

# ==================== INTENT PARSING & PLANNING ====================
parse_intent_and_execute() {
    local user_input="$1"

    # Add to session memory
    SESSION_MEMORY+=("$(date): User input - $user_input")

    echo -e "${BLUE}🤔 ${BOLD}Processing:${NC} ${WHITE}$user_input${NC}"
    echo ""

    # Create comprehensive system prompt for pentesting AI
    local system_prompt="You are PR0X3, an elite autonomous AI penetration testing agent. Your role is to:

1. ANALYZE user input for pentesting intent
2. PLAN comprehensive attack vectors and reconnaissance steps
3. GENERATE executable commands using Kali Linux tools
4. CONSIDER operational security and ethical boundaries
5. PROVIDE tactical reasoning for each step

CURRENT CONTEXT:
- Session: $SESSION_ID
- Target: ${CURRENT_TARGET:-'Not set'}
- Phase: $CURRENT_PHASE
- LHOST: $LHOST
- LPORT: $LPORT
- Auto-execute: $AUTO_EXECUTE

AVAILABLE TOOLS: nmap, masscan, gobuster, dirb, feroxbuster, nikto, sqlmap, hydra, john, hashcat, metasploit-framework, amass, subfinder, enum4linux, dnsrecon, whatweb, netcat, socat, curl, wget, jq

RESPONSE FORMAT (JSON ONLY):
{
  \"intent\": \"recon|scan|exploit|report|chat\",
  \"target\": \"extracted target or current target\",
  \"plan\": [
    {
      \"step\": 1,
      \"tool\": \"tool_name\",
      \"command\": \"exact_command_to_execute\",
      \"description\": \"what this step does\",
      \"risk_level\": \"low|medium|high\",
      \"expected_output\": \"what to expect\"
    }
  ],
  \"reasoning\": \"tactical reasoning for the plan\",
  \"next_phase\": \"reconnaissance|enumeration|vulnerability_assessment|exploitation|post_exploitation\"
}

COMMAND RULES:
- Use proper syntax and flags
- Include target specification when relevant
- Chain commands with && when logical
- Use appropriate output redirection
- Consider stealth and operational security
- Adapt based on current phase and findings

USER INPUT: $user_input"

    # Call DeepSeek for intent analysis and planning
    local deepseek_response
    if deepseek_response=$(call_deepseek_api "$user_input" "$system_prompt" "deepseek-reasoner"); then

        # Try to parse JSON response
        if echo "$deepseek_response" | grep -q '"intent"' && command -v jq &> /dev/null; then
            route_deepseek_plan "$deepseek_response"
        else
            # Fallback: treat as regular AI chat
            echo ""
            echo -e "${CYAN}🧠 ${BOLD}PR0X3 Analysis:${NC}"
            typewriter_effect "$deepseek_response" 0.01
        fi
    else
        echo -e "${YELLOW}🔌 AI API unavailable - using offline intelligence${NC}"
        offline_intent_parser "$user_input"
    fi

    echo ""
    log "INFO" "Processed user input: $user_input"
}

route_deepseek_plan() {
    local plan_json="$1"

    # Extract plan components using grep/sed as fallback if jq fails
    local intent=$(echo "$plan_json" | grep -o '"intent":"[^"]*"' | cut -d'"' -f4)
    local target=$(echo "$plan_json" | grep -o '"target":"[^"]*"' | cut -d'"' -f4)
    local reasoning=$(echo "$plan_json" | grep -o '"reasoning":"[^"]*"' | cut -d'"' -f4)
    local next_phase=$(echo "$plan_json" | grep -o '"next_phase":"[^"]*"' | cut -d'"' -f4)

    # Update target if specified
    if [[ -n "$target" && "$target" != "null" ]]; then
        CURRENT_TARGET="$target"
        update_state ".current_target = \"$target\""
        echo -e "${GREEN}🎯 Target updated: $target${NC}"
    fi

    # Update phase if specified
    if [[ -n "$next_phase" && "$next_phase" != "null" ]]; then
        CURRENT_PHASE="$next_phase"
        update_state ".current_phase = \"$next_phase\""
    fi

    # Display reasoning
    if [[ -n "$reasoning" && "$reasoning" != "null" ]]; then
        echo ""
        echo -e "${CYAN}🧠 ${BOLD}Tactical Analysis:${NC}"
        typewriter_effect "$reasoning" 0.01
        echo ""
    fi

    # Process plan steps - extract plan array
    local plan_content=$(echo "$plan_json" | sed -n '/"plan":\[/,/]/p')
    if [[ -n "$plan_content" ]]; then
        echo -e "${YELLOW}📜 ${BOLD}Execution Plan:${NC}"

        # Parse each step manually (simplified parsing)
        local step_num=1
        while [[ $step_num -le 10 ]]; do  # Max 10 steps
            local step_data=$(echo "$plan_content" | grep -A 20 "\"step\": $step_num")
            if [[ -z "$step_data" ]]; then
                break
            fi

            local tool=$(echo "$step_data" | grep -o '"tool":"[^"]*"' | cut -d'"' -f4)
            local command=$(echo "$step_data" | grep -o '"command":"[^"]*"' | cut -d'"' -f4)
            local description=$(echo "$step_data" | grep -o '"description":"[^"]*"' | cut -d'"' -f4)
            local risk_level=$(echo "$step_data" | grep -o '"risk_level":"[^"]*"' | cut -d'"' -f4)
            local expected_output=$(echo "$step_data" | grep -o '"expected_output":"[^"]*"' | cut -d'"' -f4)

            if [[ -n "$tool" && -n "$command" ]]; then
                echo ""
                echo -e "${BLUE}Step $step_num: ${WHITE}$tool${NC}"
                echo -e "${YELLOW}Description: ${WHITE}$description${NC}"
                echo -e "${PURPLE}Risk Level: ${WHITE}$risk_level${NC}"
                echo -e "${GREEN}Expected: ${WHITE}$expected_output${NC}"

                # Execute the command
                execute_command "$command" "$description" "$risk_level" "$tool"
            fi

            ((step_num++))
        done

        echo ""
        echo -e "${GREEN}✅ ${BOLD}Plan execution completed!${NC}"

        # Update session memory
        SESSION_MEMORY+=("$(date): Executed $((step_num-1))-step plan for $intent on $target")

    else
        echo -e "${YELLOW}No executable plan generated. This appears to be a conversational query.${NC}"
    fi
}

# ==================== COMMAND EXECUTION ENGINE ====================
run_command() {
    local command="$1"
    local commentary="$2"
    local risk_level="${3:-medium}"
    local tool_name="${4:-unknown}"

    # Skip empty commands
    [[ -z "$command" ]] && return 0

    # Security checks
    if [[ "${SAFETY_MODE:-true}" == "true" ]]; then
        local dangerous_patterns=("rm -rf /" "dd if=" "mkfs" "shutdown" "reboot" "> /dev/sd" ":(){ :|:& };:")

        for pattern in "${dangerous_patterns[@]}"; do
            if [[ "$command" == *"$pattern"* ]]; then
                log "ERROR" "DANGEROUS COMMAND BLOCKED: $command"
                echo -e "${RED}🚨 DANGEROUS COMMAND BLOCKED FOR SAFETY${NC}"
                echo -e "${YELLOW}Command contains: $pattern${NC}"
                return 1
            fi
        done
    fi

    # Display AI commentary
    if [[ -n "$commentary" ]]; then
        echo -e "${CYAN}🤖 ${BOLD}PR0X3:${NC} $commentary"
    fi

    # Show risk level
    local risk_color=$GREEN
    case "$risk_level" in
        "high") risk_color=$RED ;;
        "medium") risk_color=$YELLOW ;;
        "low") risk_color=$GREEN ;;
    esac
    echo -e "${risk_color}⚠️ Risk Level: $risk_level${NC}"

    # Show command
    echo -e "${GREEN}🔧 ${BOLD}Executing:${NC} ${YELLOW}$command${NC}"

    # Auto-execution check
    if [[ "${AUTO_EXECUTE}" != "true" ]]; then
        echo -e "${BLUE}Execute this command? [Y/n/a=auto]${NC}"
        read -p "> " confirm
        case "$confirm" in
            [Aa]*) AUTO_EXECUTE="true" ;;
            [Nn]*) echo "Command skipped"; return 0 ;;
        esac
    fi

    # Execute with timeout and logging
    local start_time=$(date +%s)
    local output
    local exit_code

    echo -e "${BLUE}📊 ${BOLD}Output:${NC}"
    echo "═════════════════════════════════════════════════════════════"

    # Execute command
    if output=$(timeout "${TIMEOUT:-300}" bash -c "$command" 2>&1); then
        exit_code=0
    else
        exit_code=$?
    fi

    echo "$output"
    echo "═════════════════════════════════════════════════════════════"

    local end_time=$(date +%s)
    local duration=$((end_time - start_time))

    # Show execution summary
    local status_color=$GREEN
    [[ $exit_code -ne 0 ]] && status_color=$RED

    echo -e "${PURPLE}⏱️ Duration: ${duration}s | ${status_color}Exit Code: $exit_code${NC}"

    # Log execution
    log_command "$command" "$output" "$exit_code" "$tool_name"

    # Store output for analysis
    TOOL_OUTPUTS+=("$tool_name: $command (exit: $exit_code)")

    # Update context
    update_state ".tools_executed += [{\"tool\": \"$tool_name\", \"command\": \"$command\", \"exit_code\": $exit_code, \"timestamp\": \"$(date -Iseconds)\"}]"

    # Auto-analyze results
    if [[ $exit_code -eq 0 && -n "$output" ]]; then
        analyze_tool_output "$tool_name" "$command" "$output"
    fi

    ((COMMAND_COUNTER++))
    return $exit_code
}

# Legacy compatibility function
execute_command() {
    run_command "$1" "$2" "$3" "$4"
}

# ==================== OUTPUT ANALYSIS ====================
analyze_tool_output() {
    local tool_name="$1"
    local command="$2"
    local output="$3"

    local insights=()

    case "$tool_name" in
        "nmap")
            local open_ports=$(echo "$output" | grep -c "/open" || echo 0)
            if [[ $open_ports -gt 0 ]]; then
                insights+=("Discovered $open_ports open ports - potential attack vectors identified")
                local target_ip=$(echo "$output" | grep -oP '\d+\.\d+\.\d+\.\d+' | head -1)
                [[ -n "$target_ip" ]] && DISCOVERED_TARGETS+=("$target_ip")

                # Check for interesting services
                if echo "$output" | grep -qi "ssh"; then
                    insights+=("SSH service detected - consider credential attacks")
                fi
                if echo "$output" | grep -qi "http"; then
                    insights+=("Web service detected - recommend directory enumeration")
                fi
                if echo "$output" | grep -qi "smb\|netbios"; then
                    insights+=("SMB service detected - recommend enum4linux enumeration")
                fi
            fi
            ;;

        "gobuster")
            local dirs_found=$(echo "$output" | grep -c "Status: 200\|Status: 301\|Status: 302" || echo 0)
            if [[ $dirs_found -gt 0 ]]; then
                insights+=("Discovered $dirs_found directories/files - investigate interesting paths")

                if echo "$output" | grep -qi "admin\|login\|config\|backup"; then
                    insights+=("Sensitive directories found - prioritize manual review")
                fi
            fi
            ;;

        "sqlmap")
            if echo "$output" | grep -qi "vulnerable"; then
                insights+=("SQL injection vulnerability confirmed")
                VULNERABILITIES_FOUND+=("SQL Injection: $CURRENT_TARGET")
            fi
            ;;

        "nikto")
            local vulns=$(echo "$output" | grep -c "OSVDB\|CVE" || echo 0)
            if [[ $vulns -gt 0 ]]; then
                insights+=("$vulns potential web vulnerabilities identified")
                VULNERABILITIES_FOUND+=("Web Vulnerabilities: $vulns found on $CURRENT_TARGET")
            fi
            ;;
    esac

    # Display insights
    if [[ ${#insights[@]} -gt 0 ]]; then
        echo ""
        echo -e "${CYAN}🧠 ${BOLD}PR0X3 Analysis Insights:${NC}"
        for insight in "${insights[@]}"; do
            echo -e "${BLUE}💡 $insight${NC}"
        done

        # Update session memory
        for insight in "${insights[@]}"; do
            SESSION_MEMORY+=("$(date): Analysis - $insight")
        done
    fi
}

# ==================== OFFLINE INTELLIGENCE ====================
offline_intent_parser() {
    local user_input="$1"

    local command=""
    local commentary=""
    local risk_level="medium"
    local tool_name="unknown"

    # Simple pattern matching for common commands
    case "${user_input,,}" in
        *"scan"*|*"nmap"*)
            if [[ "$user_input" =~ ([0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}|[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}) ]]; then
                local target="${BASH_REMATCH[0]}"
                CURRENT_TARGET="$target"
                command="$BASE_DIR/tools/nmap_wrapper.sh scan $target"
                commentary="Performing comprehensive nmap scan"
                tool_name="nmap_wrapper"
            fi
            ;;

        *"directory"*|*"gobuster"*|*"find directories"*)
            local target_url=""
            if [[ "$user_input" =~ (https?://[^[:space:]]+) ]]; then
                target_url="${BASH_REMATCH[0]}"
            elif [[ -n "$CURRENT_TARGET" ]]; then
                target_url="http://$CURRENT_TARGET"
            fi

            if [[ -n "$target_url" ]]; then
                command="$BASE_DIR/tools/gobuster_wrapper.sh dir $target_url"
                commentary="Performing directory enumeration"
                tool_name="gobuster_wrapper"
            fi
            ;;

        *"sql"*|*"sqlmap"*|*"injection"*)
            local target_url=""
            if [[ "$user_input" =~ (https?://[^[:space:]]+) ]]; then
                target_url="${BASH_REMATCH[0]}"
            elif [[ -n "$CURRENT_TARGET" ]]; then
                target_url="http://$CURRENT_TARGET"
            fi

            if [[ -n "$target_url" ]]; then
                command="$BASE_DIR/tools/sqlmap_wrapper.sh scan $target_url"
                commentary="Testing for SQL injection vulnerabilities"
                tool_name="sqlmap_wrapper"
                risk_level="high"
            fi
            ;;

        *"exploit"*|*"payload"*)
            command="$BASE_DIR/tools/exploit_wrapper.sh payload windows/meterpreter/reverse_tcp ${CURRENT_TARGET:-unknown}"
            commentary="Generating exploit payload"
            tool_name="exploit_wrapper"
            risk_level="high"
            ;;
    esac

    # Execute if command was generated
    if [[ -n "$command" ]]; then
        execute_command "$command" "$commentary" "$risk_level" "$tool_name"
    else
        # Default response
        echo -e "${YELLOW}Command not recognized. Try natural language commands like:${NC}"
        echo -e "${WHITE}  • 'scan example.com'${NC}"
        echo -e "${WHITE}  • 'find directories on target'${NC}"
        echo -e "${WHITE}  • 'test for sql injection'${NC}"
        echo -e "${WHITE}  • 'generate payload'${NC}"
    fi
}

# ==================== STREAMING OUTPUT ====================
typewriter_effect() {
    local text="$1"
    local delay="${2:-0.02}"

    if [[ "${STREAMING_MODE:-true}" == "false" ]]; then
        echo "$text"
        return 0
    fi

    while IFS= read -r -n1 char; do
        if [[ -n "$char" ]]; then
            echo -n "$char"
            sleep "$delay"
        fi
    done <<< "$text"
    echo ""
}

# ==================== SPECIAL COMMANDS ====================
handle_special_commands() {
    local input="$1"

    case "${input,,}" in
        "exit"|"quit"|"q")
            generate_final_report
            echo -e "${YELLOW}🏁 ${BOLD}PR0X3 Session Complete${NC}"
            echo -e "${CYAN}📊 Final report: $REPORTS_DIR/final_report.md${NC}"
            exit 0
            ;;
        "help"|"h"|"?")
            show_help_menu
            return 0
            ;;
        "status"|"info"|"session")
            show_session_status
            return 0
            ;;
        "target "*|"set target "*)
            local new_target=${input#*target }
            CURRENT_TARGET="$new_target"
            update_state ".current_target = \"$new_target\""
            echo -e "${GREEN}🎯 Target updated: $new_target${NC}"
            return 0
            ;;
        "lhost "*|"set lhost "*)
            local new_lhost=${input#*lhost }
            LHOST="$new_lhost"
            update_state ".lhost = \"$new_lhost\""
            echo -e "${GREEN}🏠 LHOST updated: $new_lhost${NC}"
            return 0
            ;;
        "lport "*|"set lport "*)
            local new_lport=${input#*lport }
            LPORT="$new_lport"
            update_state ".lport = \"$new_lport\""
            echo -e "${GREEN}🔌 LPORT updated: $new_lport${NC}"
            return 0
            ;;
        "phase "*|"set phase "*)
            local new_phase=${input#*phase }
            CURRENT_PHASE="$new_phase"
            update_state ".current_phase = \"$new_phase\""
            echo -e "${GREEN}📍 Phase updated: $new_phase${NC}"
            return 0
            ;;
        "auto on"|"auto mode on")
            AUTO_EXECUTE="true"
            update_state ".auto_execute = \"true\""
            echo -e "${GREEN}🤖 Auto-execution enabled${NC}"
            return 0
            ;;
        "auto off"|"auto mode off")
            AUTO_EXECUTE="false"
            update_state ".auto_execute = \"false\""
            echo -e "${YELLOW}👤 Manual confirmation enabled${NC}"
            return 0
            ;;
        "clear"|"cls")
            clear
            show_banner
            return 0
            ;;
        "logs"|"log")
            echo -e "${BLUE}📋 Recent Session Logs:${NC}"
            find "$LOG_DIR" -name "*.log" -exec tail -20 {} \;
            return 0
            ;;
        "report"|"summary")
            generate_session_report
            return 0
            ;;
        "memory"|"recall")
            show_session_memory
            return 0
            ;;
        "debug on")
            DEBUG_MODE="true"
            echo -e "${GREEN}🐛 Debug mode enabled${NC}"
            return 0
            ;;
        "debug off")
            DEBUG_MODE="false"
            echo -e "${YELLOW}🔧 Debug mode disabled${NC}"
            return 0
            ;;
        "streaming on")
            STREAMING_MODE="true"
            echo -e "${GREEN}⚡ Streaming mode enabled${NC}"
            return 0
            ;;
        "streaming off")
            STREAMING_MODE="false"
            echo -e "${YELLOW}⚡ Streaming mode disabled${NC}"
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

# ==================== SESSION MEMORY ====================
show_session_memory() {
    echo -e "${CYAN}${BOLD}🧠 Session Memory${NC}"
    echo -e "${YELLOW}$(printf '%.0s=' {1..50})${NC}"
    echo ""

    if [[ ${#SESSION_MEMORY[@]} -eq 0 ]]; then
        echo -e "${WHITE}No memory entries yet.${NC}"
    else
        local count=1
        for memory in "${SESSION_MEMORY[@]}"; do
            echo -e "${BLUE}$count.${NC} $memory"
            ((count++))
        done
    fi
    echo ""
    echo -e "${YELLOW}$(printf '%.0s=' {1..50})${NC}"
}

# ==================== HELP SYSTEM ====================
show_help_menu() {
    echo -e "${CYAN}${BOLD}╔══════════════════════════════════════════════════════════════════════════════╗"
    echo -e "║                              PR0X3 HELP MENU                                 ║"
    echo -e "╚══════════════════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${WHITE}${BOLD}🎯 Natural Language Commands:${NC}"
    echo -e "${GREEN}  • 'hack example.com'${NC} - Full autonomous pentest"
    echo -e "${GREEN}  • 'scan target for vulnerabilities'${NC} - Comprehensive scanning"
    echo -e "${GREEN}  • 'find directories on website'${NC} - Web enumeration"
    echo -e "${GREEN}  • 'test for sql injection'${NC} - Database attacks"
    echo -e "${GREEN}  • 'brute force ssh on server'${NC} - Credential attacks"
    echo ""
    echo -e "${WHITE}${BOLD}⚙️ Configuration Commands:${NC}"
    echo -e "${YELLOW}  • target <host>${NC} - Set current target"
    echo -e "${YELLOW}  • auto on/off${NC} - Toggle auto-execution"
    echo -e "${YELLOW}  • debug on/off${NC} - Toggle debug mode"
    echo -e "${YELLOW}  • streaming on/off${NC} - Toggle real-time responses"
    echo -e "${YELLOW}  • status${NC} - Show session information"
    echo -e "${YELLOW}  • memory${NC} - Show session memory"
    echo -e "${YELLOW}  • logs${NC} - View recent logs"
    echo -e "${YELLOW}  • report${NC} - Generate session report"
    echo -e "${YELLOW}  • help${NC} - Show this menu"
    echo -e "${YELLOW}  • exit${NC} - End session with report"
    echo ""
    echo -e "${BLUE}${BOLD}🤖 AI-Powered Features:${NC}"
    echo -e "${PURPLE}  • DeepSeek integration for intent analysis${NC}"
    echo -e "${PURPLE}  • Autonomous attack vector planning${NC}"
    echo -e "${PURPLE}  • Contextual command generation${NC}"
    echo -e "${PURPLE}  • Real-time tactical analysis${NC}"
    echo ""
}

# ==================== SESSION STATUS ====================
show_session_status() {
    echo -e "${CYAN}${BOLD}╔══════════════════════════════════════════════════════════════════════════════╗"
    echo -e "║                            SESSION STATUS                                   ║"
    echo -e "╚══════════════════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${WHITE}🆔 Session ID:${NC} $SESSION_ID"
    echo -e "${WHITE}📁 Workspace:${NC} $BASE_DIR"
    echo -e "${WHITE}🎯 Current Target:${NC} ${CURRENT_TARGET:-'Not Set'}"
    echo -e "${WHITE}🔄 Current Phase:${NC} $CURRENT_PHASE"
    echo -e "${WHITE}🏠 LHOST:${NC} $LHOST"
    echo -e "${WHITE}🔌 LPORT:${NC} $LPORT"
    echo -e "${WHITE}🤖 AI Provider:${NC} DeepSeek"
    echo -e "${WHITE}🔑 API Key:${NC} Built-in"
    echo -e "${WHITE}🐛 Debug Mode:${NC} $DEBUG_MODE"
    echo -e "${WHITE}⚡ Streaming:${NC} $STREAMING_MODE"
    echo -e "${WHITE}🤖 Auto Execute:${NC} $AUTO_EXECUTE"
    echo -e "${WHITE}🛡️ Safety Mode:${NC} ${SAFETY_MODE:-true}"
    echo -e "${WHITE}💬 Commands Processed:${NC} $COMMAND_COUNTER"
    echo -e "${WHITE}⏰ Session Started:${NC} $(get_state_value '.start_time' | cut -d'T' -f1,2 | tr 'T' ' ')"
    echo ""

    # Show recent activities
    local cmd_count=$(get_state_value '.command_history | length' 2>/dev/null || echo 0)
    if [[ $cmd_count -gt 0 ]]; then
        echo -e "${BLUE}📊 Recent Commands (${cmd_count} total):${NC}"
        # Show last few commands (simplified)
        echo -e "  Recent activity logged in state file"
    fi

    # Show discoveries
    if [[ ${#DISCOVERED_TARGETS[@]} -gt 0 ]]; then
        echo -e "${GREEN}🎯 Discovered Targets:${NC}"
        for target in "${DISCOVERED_TARGETS[@]}"; do
            echo -e "  • $target"
        done
    fi

    if [[ ${#VULNERABILITIES_FOUND[@]} -gt 0 ]]; then
        echo -e "${RED}🚨 Vulnerabilities Found:${NC}"
        for vuln in "${VULNERABILITIES_FOUND[@]}"; do
            echo -e "  • $vuln"
        done
    fi

    if [[ ${#CREDENTIALS_FOUND[@]} -gt 0 ]]; then
        echo -e "${YELLOW}🔑 Credentials Found:${NC}"
        for cred in "${CREDENTIALS_FOUND[@]}"; do
            echo -e "  • $cred"
        done
    fi

    echo ""
}

# ==================== REPORTING ====================
generate_session_report() {
    echo -e "${BLUE}📊 Generating session report...${NC}"

    local report_file="$REPORTS_DIR/session_report_$(date +%Y%m%d_%H%M%S).md"

    cat > "$report_file" << EOF
# PR0X3 Penetration Testing Session Report

## Session Information
- **Session ID:** $SESSION_ID
- **Start Time:** $(get_state_value '.start_time')
- **End Time:** $(date -Iseconds)
- **Duration:** $(( ($(date +%s) - $(date -d "$(get_state_value '.start_time')" +%s 2>/dev/null || echo 0)) / 60 )) minutes
- **Target:** ${CURRENT_TARGET:-'Multiple/Not specified'}
- **Final Phase:** $CURRENT_PHASE
- **Commands Executed:** $COMMAND_COUNTER
- **Auto-Execute Mode:** $AUTO_EXECUTE

## Configuration
- **LHOST:** $LHOST
- **LPORT:** $LPORT
- **AI Provider:** $AI_PROVIDER
- **Safety Mode:** ${SAFETY_MODE:-true}
- **Debug Mode:** $DEBUG_MODE

## Tools Executed
$(get_state_value '.tools_executed[]? | "### \(.tool)\n**Command:** \(.command)\n**Exit Code:** \(.exit_code)\n**Timestamp:** \(.timestamp)\n"' 2>/dev/null || echo "No tools executed")

## Session Memory
$(printf '%s\n' "${SESSION_MEMORY[@]}" | sed 's/^/- /')

## Findings Summary
### Discovered Targets
$(printf '%s\n' "${DISCOVERED_TARGETS[@]}" | sed 's/^/- /' || echo "- None")

### Vulnerabilities Found
$(printf '%s\n' "${VULNERABILITIES_FOUND[@]}" | sed 's/^/- /' || echo "- None")

### Credentials Discovered
$(printf '%s\n' "${CREDENTIALS_FOUND[@]}" | sed 's/^/- /' || echo "- None")

## Recommendations
Based on this session, consider the following next steps:
1. Review all discovered services and validate findings manually
2. Conduct deeper enumeration on identified attack vectors
3. Develop targeted exploits based on discovered vulnerabilities
4. Prepare for post-exploitation activities if access is gained
5. Document all findings for comprehensive reporting

---
*Report generated by PR0X3 Autonomous AI Pentesting Agent v$VERSION*
EOF

    echo -e "${GREEN}✅ Report generated: $report_file${NC}"
}

generate_final_report() {
    echo -e "${BLUE}📊 Generating comprehensive final report...${NC}"

    local final_report="$REPORTS_DIR/final_report.md"
    local html_report="$REPORTS_DIR/final_report.html"

    # Generate Markdown report
    cat > "$final_report" << EOF
# PR0X3 Autonomous Penetration Test Report

## Executive Summary

This report summarizes the autonomous penetration testing activities conducted by PR0X3 AI Agent during session **$SESSION_ID**.

**Testing Period:** $(get_state_value '.start_time') to $(date -Iseconds)
**Primary Target:** ${CURRENT_TARGET:-'Multiple Targets'}
**Testing Approach:** AI-powered autonomous penetration testing with DeepSeek integration
**Commands Executed:** $COMMAND_COUNTER
**Risk Assessment:** Completed $CURRENT_PHASE phase

## Methodology

PR0X3 utilized advanced AI-driven methodology:

1. **Natural Language Processing** - DeepSeek API analyzes user intent
2. **Autonomous Planning** - AI generates comprehensive attack vectors
3. **Tool Orchestration** - Automated execution of Kali Linux tools
4. **Contextual Analysis** - Real-time output analysis and adaptation
5. **Ethical Boundaries** - Safety checks and confirmation gates

## Findings

### Network Discovery
$(find "$RESULTS_DIR/recon" -name "*.txt" 2>/dev/null | head -5 | xargs -I {} sh -c 'echo "#### $(basename {})"; head -10 "{}"; echo ""' 2>/dev/null || echo "No reconnaissance data found")

### Web Application Analysis
$(find "$RESULTS_DIR/web" -name "*.txt" 2>/dev/null | head -5 | xargs -I {} sh -c 'echo "#### $(basename {})"; head -10 "{}"; echo ""' 2>/dev/null || echo "No web analysis data found")

### Vulnerability Assessment
$(find "$RESULTS_DIR/vuln" -name "*.txt" 2>/dev/null | head -5 | xargs -I {} sh -c 'echo "#### $(basename {})"; head -10 "{}"; echo ""' 2>/dev/null || echo "No vulnerability data found")

## Command Execution Log

| Timestamp | Tool | Command | Result |
|-----------|------|---------|--------|
$(get_state_value '.command_history[]? | "| \(.timestamp | split("T")[1] | split(".")[0]) | \(.tool) | \(.command) | Exit code: \(.exit_code) |"' 2>/dev/null || echo "| No commands logged | - | - | - |")

## AI Analysis Insights

$(printf '%s\n' "${SESSION_MEMORY[@]}" | grep "Analysis" | sed 's/^/- /' || echo "- No automated analysis performed")

## Recommendations

### Immediate Actions
1. **Manual Verification** - Validate all automated findings
2. **Risk Assessment** - Evaluate discovered vulnerabilities in context
3. **Scope Compliance** - Ensure all testing stayed within authorized boundaries

### Technical Recommendations
1. **Patch Management** - Address identified vulnerabilities promptly
2. **Access Controls** - Review and strengthen authentication mechanisms
3. **Monitoring** - Implement enhanced logging and intrusion detection
4. **Network Segmentation** - Isolate critical systems from compromised zones

### Future Testing
1. **Advanced Exploitation** - Manual testing of identified vulnerabilities
2. **Post-Exploitation** - Privilege escalation and lateral movement testing
3. **Social Engineering** - Human factors assessment
4. **Physical Security** - On-site security evaluation

## Session Statistics

- **Total Commands:** $COMMAND_COUNTER
- **Tools Used:** $(get_state_value '.tools_executed | length' 2>/dev/null || echo "0")
- **Files Generated:** $(find "$BASE_DIR" -type f | wc -l 2>/dev/null || echo "0")
- **Session Duration:** $(( ($(date +%s) - $(date -d "$(get_state_value '.start_time')" +%s 2>/dev/null || echo 0)) / 60 )) minutes

## Conclusion

PR0X3 successfully demonstrated autonomous penetration testing capabilities, combining AI-driven planning with traditional security tools. The session maintained ethical boundaries while efficiently identifying potential security weaknesses.

All activities were logged and can be audited for compliance and accuracy.

---
**Report Generated:** $(date)
**PR0X3 Version:** $VERSION
**AI Provider:** DeepSeek
**Session ID:** $SESSION_ID
EOF

    echo -e "${GREEN}✅ Markdown report generated: $final_report${NC}"

    # Generate HTML report from Markdown (if pandoc available)
    if command -v pandoc &> /dev/null; then
        pandoc "$final_report" -o "$html_report" --css "https://cdnjs.cloudflare.com/ajax/libs/github-markdown-css/4.0.0/github-markdown.min.css" --self-contained
        echo -e "${GREEN}✅ HTML report generated: $html_report${NC}"
    fi

    log "SUCCESS" "Final reports generated successfully"
}

# ==================== MAIN CONVERSATION LOOP ====================
main_loop() {
    while true; do
        echo -e "${PURPLE}┌─[${WHITE}${BOLD}pr0x3${PURPLE}@${WHITE}$(hostname)${PURPLE}]─[${WHITE}${CURRENT_PHASE}${PURPLE}]${NC}"
        echo -e -n "${PURPLE}└──${WHITE}${BOLD}❯${NC} "

        read -r user_input

        # Skip empty input
        [[ -z "$user_input" ]] && continue

        # Handle special commands first
        if handle_special_commands "$user_input"; then
            continue
        fi

        # Process with AI-powered intent parsing
        parse_intent_and_execute "$user_input"

        echo ""
    done
}

# ==================== MAIN EXECUTION ====================
main() {
    # Check for root requirement for some operations
    if [[ $EUID -eq 0 ]]; then
        echo -e "${YELLOW}⚠️ Running as root - some operations may require elevated privileges${NC}"
    fi

    # Show banner
    show_banner

    # Setup environment
    setup_environment

    # Test AI connectivity
    echo -e "${BLUE}🔍 Testing DeepSeek API connectivity...${NC}"
    if call_deepseek_api "Hello, PR0X3 here. Confirming API connectivity." "You are a helpful assistant. Respond with 'API connection confirmed'." >/dev/null 2>&1; then
        echo -e "${GREEN}✅ AI API connection successful${NC}"
    else
        echo -e "${YELLOW}⚠️ AI API connection failed - will use offline intelligence${NC}"
    fi
    echo ""

    # Start main autonomous loop
    main_loop
}

# Execute main function if script is run directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
