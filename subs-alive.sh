#!/bin/bash

# Enhanced version with DNS validation
# Usage: ./find-alive-sub.sh -f subs.txt -o alive.txt [-d] [-p]

INPUT_FILE=""
OUTPUT_FILE="alive-subs.txt"
TIMEOUT=2
COUNT=2
CHECK_DNS=true
CHECK_HTTP=false

usage() {
    cat << EOF
Enhanced Subdomain Alive Checker
================================
Usage: $0 -f <input-file> [options]

Options:
  -f, --file     Input file with subdomains (required)
  -o, --output   Output file (default: alive-subs.txt)
  -t, --timeout  Ping timeout seconds (default: 2)
  -c, --count    Ping attempts (default: 2)
  -d, --dns-only Check DNS only (no ping)
  -p, --http     Also check HTTP/HTTPS (curl)
  -h, --help     Show this help

Examples:
  $0 -f subs.txt -o alive.txt
  $0 -f subs.txt -d              (DNS check only)
  $0 -f subs.txt -p              (Also check HTTP)
EOF
    exit 1
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -f|--file) INPUT_FILE="$2"; shift 2 ;;
        -o|--output) OUTPUT_FILE="$2"; shift 2 ;;
        -t|--timeout) TIMEOUT="$2"; shift 2 ;;
        -c|--count) COUNT="$2"; shift 2 ;;
        -d|--dns-only) CHECK_DNS=true; CHECK_PING=false; shift ;;
        -p|--http) CHECK_HTTP=true; shift ;;
        -h|--help) usage ;;
        *) echo "Unknown option: $1"; usage ;;
    esac
done

[[ -z "$INPUT_FILE" ]] && { echo "Error: Input file required!"; usage; }
[[ ! -f "$INPUT_FILE" ]] && { echo "Error: File '$INPUT_FILE' not found!"; exit 1; }

echo "========================================="
echo "Enhanced Subdomain Scanner"
echo "========================================="
echo "Input:        $INPUT_FILE"
echo "Output:       $OUTPUT_FILE"
echo "Mode:         $( [ "$CHECK_PING" != false ] && echo "Ping+DNS" || echo "DNS Only" )"
echo "HTTP Check:   $([ "$CHECK_HTTP" = true ] && echo "Yes" || echo "No")"
echo "========================================="

> "$OUTPUT_FILE"
TOTAL=0
LIVE=0
DNS_ONLY=0

while IFS= read -r domain || [[ -n "$domain" ]]; do
    [[ -z "$domain" || "$domain" =~ ^[[:space:]]*# ]] && continue
    domain=$(echo "$domain" | xargs)
    ((TOTAL++))
    
    echo -n "[$TOTAL] $domain ... "
    
    # Check DNS first
    IP=$(dig +short "$domain" 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | head -1)
    
    if [[ -n "$IP" ]]; then
        # DNS resolves
        if [ "$CHECK_PING" != false ]; then
            # Try ping
            if ping -c "$COUNT" -W "$TIMEOUT" "$domain" >/dev/null 2>&1; then
                echo "✓ LIVE [$IP]"
                echo "$domain" >> "$OUTPUT_FILE"
                ((LIVE++))
            else
                echo "✗ DNS ONLY [$IP] (no ping)"
                ((DNS_ONLY++))
            fi
        else
            # DNS only mode
            echo "✓ DNS [$IP]"
            echo "$domain" >> "$OUTPUT_FILE"
            ((LIVE++))
        fi
        
        # Optional HTTP check
        if [ "$CHECK_HTTP" = true ]; then
            if curl -s -I -m 5 "http://$domain" >/dev/null 2>&1 || \
               curl -s -I -m 5 "https://$domain" >/dev/null 2>&1; then
                echo "  → HTTP/HTTPS accessible"
            fi
        fi
    else
        echo "✗ NO DNS"
    fi
    
done < "$INPUT_FILE"

echo "========================================="
echo "RESULTS:"
echo "  Total checked:   $TOTAL"
echo "  Live:            $LIVE"
if [ "$CHECK_PING" != false ]; then
    echo "  DNS only:        $DNS_ONLY"
fi
echo "  Saved to:        $OUTPUT_FILE"
echo "========================================="
