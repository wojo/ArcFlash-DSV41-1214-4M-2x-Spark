---
name: Bug report
about: Report a crash, build failure, or wrong output on 2x DGX Spark
labels: bug
---

### Environment
- **Commit / branch:** `git rev-parse --short HEAD`
- **Hardware / Driver:** `nvidia-smi --query-gpu=name,driver_version --format=csv,noheader`
- **OS / Kernel:** `uname -a`
- **Model checkpoint:** DERISKED 2.92 bpw / stock 2.92 bpw
- **`scripts/local.sh` overrides** *(strip any personal hostnames/IPs)*:

### What Happened
Describe the failure and paste the relevant tail of `docker logs dsv41-1017-exl3-tf` (rank 0 and rank 1).
