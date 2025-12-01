#!/bin/bash

# ============================================================
# DiskMark - FIO Disk Benchmark Tool (Interactive, JSON parsing)
# Author: Guilherme Campos
# LinkedIn: https://www.linkedin.com/in/guilherme-campos353/
# Repository: https://github.com/guicampos21/DiskMark.git
#
# Description:
# Interactive disk benchmarking (CrystalDiskMark-style) using fio.
# - Runs sequential and random tests with configurable queue depth and block size
# - JSON parsing (via Python) for robust, version-agnostic metrics
# - Auto-installs dependencies (fio) using your distro package manager
# - Spinner, system header, and machine-readable log output
#
# License:
# SPDX-License-Identifier: GPL-3.0-or-later
# (See project README for licensing instructions and attribution requirements.)
# ============================================================

# --- CONFIG ---
LOG_FILE="benchmark_$(date +%Y%m%d_%H%M%S).log"

# --- COLORS & STYLES ---
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

# --- HELPERS ---
log() {
  echo -e "$1"
  echo -e "$1" | sed 's/\x1b\[[0-9;]*m//g' >> "$LOG_FILE"
}

spinner() {
  local pid=$1
  local delay=0.1
  local spinstr='|/-\'
  while ps -p "$pid" >/dev/null 2>&1; do
    local temp=${spinstr#?}
    printf " [%c]  " "$spinstr"
    spinstr=$temp${spinstr%"$temp"}
    sleep $delay
    printf "\b\b\b\b\b\b"
  done
  printf "      \b\b\b\b\b\b"
}

# --- SMART DEPENDENCY HANDLER (root-aware) ---
check_and_install_dependencies() {
  local missing=()
  local pkg_manager=""
  local install_cmd=""
  local sudo_cmd=""

  # Required
  if ! command -v fio >/dev/null 2>&1; then
    missing+=("fio")
  fi

  # Nothing missing
  if [ ${#missing[@]} -eq 0 ]; then
    return 0
  fi

  echo -e "${YELLOW}⚠ Missing dependencies detected: ${missing[*]}${NC}"

  # Root vs sudo
  if [ "$EUID" -ne 0 ]; then
    if command -v sudo >/dev/null 2>&1; then
      sudo_cmd="sudo"
    else
      echo -e "${RED}Error: You are not root and 'sudo' is not installed.${NC}"
      echo "Please run as root or install dependencies manually: ${missing[*]}"
      exit 1
    fi
  fi

  # Package manager
  if command -v apt >/dev/null 2>&1; then
    pkg_manager="apt"
    install_cmd="$sudo_cmd apt update && $sudo_cmd apt install -y"
  elif command -v dnf >/dev/null 2>&1; then
    pkg_manager="dnf"
    install_cmd="$sudo_cmd dnf install -y"
  elif command -v yum >/dev/null 2>&1; then
    pkg_manager="yum"
    install_cmd="$sudo_cmd yum install -y"
  elif command -v pacman >/dev/null 2>&1; then
    pkg_manager="pacman"
    install_cmd="$sudo_cmd pacman -S --noconfirm"
  elif command -v apk >/dev/null 2>&1; then
    pkg_manager="apk"
    install_cmd="$sudo_cmd apk add"
  else
    echo -e "${RED}Error: Could not detect a supported package manager.${NC}"
    echo "Install manually: ${missing[*]}"
    exit 1
  fi

  # Prompt (default Yes)
  read -p "Install missing dependencies using '$pkg_manager'? [Y/n]: " CONFIRM
  CONFIRM=${CONFIRM:-Y}

  if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo -e "${CYAN}Installing ${missing[*]}...${NC}"
    eval "$install_cmd ${missing[*]}"
    if [ $? -eq 0 ]; then
      echo -e "${GREEN}Installation completed successfully!${NC}"
      echo "---------------------------------------------------"
    else
      echo -e "${RED}Installation failed. Check connectivity/permissions.${NC}"
      exit 1
    fi
  else
    echo -e "${RED}Installation canceled. The script cannot continue.${NC}"
    exit 1
  fi
}

print_system_info() {
  log "==================================================="
  log "              DISK BENCHMARK REPORT"
  log "              Date: $(date)"
  log "==================================================="
  log "Host:     $(hostname)"
  log "Kernel:   $(uname -r)"

  # CPU: try lscpu (locale-independent); fallback to /proc/cpuinfo
  local CPU_LINE=""
  if command -v lscpu >/dev/null 2>&1; then
    CPU_LINE="$(LC_ALL=C lscpu | sed -n 's/^Model name:[[:space:]]*//p' | head -n1)"
  fi
  if [ -z "$CPU_LINE" ] && [ -r /proc/cpuinfo ]; then
    CPU_LINE="$(awk -F: '/^model name/ {gsub(/^ +/,"",$2); print $2; exit}' /proc/cpuinfo)"
  fi
  log "CPU:      ${CPU_LINE}"

  # Memory: use /proc/meminfo (always present), convert to GiB
  local MEM_Gi
  MEM_Gi="$(awk '/^MemTotal:/ {printf "%.1fGi", $2/1024/1024}' /proc/meminfo)"
  log "Memory:   ${MEM_Gi}"

  log "===================================================\n"
}

# --- MAIN ---
clear
echo -e "${CYAN}${BOLD}=== DiskMark Benchmark Tool (Dependencies Auto-Install) ===${NC}"
check_and_install_dependencies
echo "Results will be saved to: $LOG_FILE"

# Target path prompt with write check
while true; do
  read -p "Target directory path for the test (e.g., /mnt/data): " TEST_DIR

  # Expand ~ to $HOME
  case "$TEST_DIR" in
    "~") TEST_DIR="$HOME" ;;
    "~/"*) TEST_DIR="${TEST_DIR/#\~/$HOME}" ;;
  esac

  TEST_DIR=${TEST_DIR%/}
  if [ -d "$TEST_DIR" ]; then
    TEST_FILE="$TEST_DIR/fio_perm_check"
    if touch "$TEST_FILE" 2>/dev/null; then
      rm "$TEST_FILE"
      break
    else
      echo -e "${RED}No write permission to '$TEST_DIR'.${NC}"
    fi
  else
    echo -e "${RED}Directory does not exist.${NC}"
  fi
done

TARGET="$TEST_DIR/fio_temp_testfile"
log "Testing at: $TEST_DIR"

# File size
read -p "Test file size (e.g., 1G, 512M) [Enter = 1G]: " SIZE
SIZE=${SIZE:-1G}
log "Test size: $SIZE"

print_system_info

# Menu
echo -e "\nChoose the test:"
echo "1) SEQ1M Q8  - Max Throughput (Backups/ISOs)"
echo "2) RND4K Q32 - Max IOPS (Databases/VMs)"
echo "3) RND4K Q1  - Real Latency (Single-queue)"
echo "4) Full Suite - All above + SEQ1M Q1"
read -p "Option: " OPTION

run_fio() {
  local name=$1
  local rw=$2
  local bs=$3
  local iodepth=$4
  local desc=$5
  local details=$6

  log "\n---------------------------------------------------"
  log "${YELLOW}Running $name...${NC}"
  log "${CYAN}ℹ $details${NC}"

  echo -ne "${YELLOW}Running benchmark... Please wait ${NC}"

  # Run fio producing JSON output
  TMP_JSON="/tmp/fio_output_$$.json"
  fio --name="$name" --filename="$TARGET" --size="$SIZE" \
      --ioengine=libaio --direct=1 --rw="$rw" --bs="$bs" \
      --iodepth="$iodepth" --numjobs=1 --runtime=30 --time_based \
      --group_reporting --output-format=json > "$TMP_JSON" &
  PID=$!
  spinner $PID
  wait $PID

  echo -e "${GREEN}Done!${NC}"

  # Parse JSON with Python (3 preferred, 2 fallback)
  local PY_CMD="python3"
  if ! command -v python3 >/dev/null 2>&1; then
    PY_CMD="python"
  fi

  read READ_BW READ_IOPS READ_LAT WRITE_BW WRITE_IOPS WRITE_LAT <<< "$(
    $PY_CMD -c "
import json
try:
    with open('$TMP_JSON') as f:
        data = json.load(f)
        job = data['jobs'][0]
        rbw = job['read']['bw'] / 1024.0      # KB/s -> MB/s
        riops = job['read']['iops']
        rlat = job['read']['lat_ns']['mean'] / 1e6  # ns -> ms
        wbw = job['write']['bw'] / 1024.0     # KB/s -> MB/s
        wiops = job['write']['iops']
        wlat = job['write']['lat_ns']['mean'] / 1e6  # ns -> ms
        print(f'{rbw:.2f} {riops:.0f} {rlat:.2f} {wbw:.2f} {wiops:.0f} {wlat:.2f}')
except Exception:
    print('0 0 0 0 0 0')
"
  )"

  rm -f "$TMP_JSON" 2>/dev/null

  log "${GREEN}Results $name:${NC}"
  log "  READ:  ${READ_BW} MB/s | ${READ_IOPS} IOPS | Latency: ${READ_LAT} ms"
  log "  WRITE: ${WRITE_BW} MB/s | ${WRITE_IOPS} IOPS | Latency: ${WRITE_LAT} ms"
}

case $OPTION in
  1)
    run_fio "SEQ1M_Q8" "readwrite" "1M" "8" \
      "Max Throughput (Queue 8)" \
      "Large blocks (1MB), 8 in-flight requests — measures peak throughput for large files (Backups, ISOs, Video)."
    ;;
  2)
    run_fio "RND4K_Q32" "randrw" "4k" "32" \
      "Max IOPS (Queue 32)" \
      "Small blocks (4KB), 32 in-flight — stresses IOPS for DB/VM workloads."
    ;;
  3)
    run_fio "RND4K_Q1" "randrw" "4k" "1" \
      "Real Latency (Queue 1)" \
      "Small blocks (4KB), single-queue — measures perceived responsiveness."
    ;;
  4)
    log "--- STARTING FULL SUITE ---"
    run_fio "SEQ1M_Q8" "readwrite" "1M" "8" \
      "Max Throughput (Queue 8)" \
      "Large blocks (1MB), 8 in-flight — peak throughput for large file operations."
    run_fio "SEQ1M_Q1" "readwrite" "1M" "1" \
      "Simple Throughput (Queue 1)" \
      "Large blocks (1MB), single-queue — basic copy (cp/rsync) without queue parallelism."
    run_fio "RND4K_Q32" "randrw" "4k" "32" \
      "Max IOPS (Queue 32)" \
      "Small blocks (4KB), 32 in-flight — stresses IOPS for DB/VM workloads."
    run_fio "RND4K_Q1" "randrw" "4k" "1" \
      "Real Latency (Queue 1)" \
      "Small blocks (4KB), single-queue — measures perceived responsiveness."
    ;;
  *)
    echo "Invalid option!"
    exit 1
    ;;
esac

rm -f "$TARGET" 2>/dev/null
log "\n==================================================="
log "${GREEN}Benchmark finished successfully!${NC}"
log "Report saved to: ${BOLD}$LOG_FILE${NC}"
