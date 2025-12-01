# DiskMark

DiskMark is an interactive disk benchmarking tool inspired by CrystalDiskMark, using **fio** as the backend and enhanced with JSON parsing for reliable metrics extraction.  
It provides sequential and random I/O tests, automatic dependency handling, performance summaries, and detailed logs — all in a friendly terminal interface.

---

## 📋 How to Use

### 1. Download the script

```bash
wget https://github.com/guicampos21/DiskMark/raw/main/diskmark.sh
chmod +x diskmark.sh
```

2. Run the script

⚠️ Most tests require administrative privileges.
```bash
sudo ./diskmark.sh
```

### 3. Follow the interactive prompts

You will be asked for:
- Test directory
- Test file size (default: 1G)
- Benchmark type
    - SEQ1M Q8 — Maximum throughput
    - RND4K Q32 — Maximum IOPS
    - RND4K Q1 — Real latency
    - Full suite
- Each test shows progress indicators and saves structured results.

### 4. View the results
At the end, you will see:
- Read/Write throughput
- IOPS
- Latency
- Device and OS information
- Full JSON-parsed benchmark report

The log is saved automatically in:
```bash
./diskmark_logs/diskmark_YYYY-MM-DD_HH-MM-SS.log
```

### ✨ Features
✅ CrystalDiskMark-style tests (SEQ1M, RND4K, QD1/QD8/QD32)
✅ Automatic fio installation (apt, dnf, pacman, zypper, apk)
✅ JSON parsing via Python for consistent metrics
✅ Progress spinner and clean UI
✅ Hardware/system information detection
✅ Machine-readable logs
✅ No fio version dependency (JSON fully supported)

### 🔧 Dependencies

The script automatically detects your Linux distribution and installs fio if missing.
Supported distros include:
- Debian/Ubuntu
- RHEL/CentOS/AlmaLinux/Rocky
- Fedora
- Arch Linux
- SUSE
- Alpine

### 📈 Output Example
```bash
---------------------------------------------------
Running SEQ1M Q8...
- Block size: 1M
- I/O Depth: 8
- Test size: 1G

Read:  2310 MB/s  
Write: 2215 MB/s
Latency Avg: 3.12 ms
---------------------------------------------------
```
Logs include:
- Timestamp
- System info
- Test parameters
- fio JSON output
- Parsed summary (throughput, IOPS, latency)

### 📝 Author
Guilherme Campos
LinkedIn: https://www.linkedin.com/in/guilherme-campos353/
Report bugs or request features by opening an issue on the repository.

### 📄 License — GNU GPL v3
This project is licensed under the GNU General Public License v3.0.

Summary:
✔ You may use, modify, and redistribute
✔ Any derivative work must also be GPLv3
✔ Source code must remain available
✔ Attribution is required
See the included LICENSE file for full terms.