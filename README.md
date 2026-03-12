# 🚀 Grafana Mikrotik VPN Monitor

> **Professional VPN Server Monitoring Dashboard for Mikrotik RouterOS**  
> Real-time visibility into VPN users, bandwidth consumption, and system resources.

![Dashboard Preview](readme/screen.png)

---

## 📊 What You Get

### **VPN Server Dashboard**
- 👥 **Active VPN Users** - Real-time count of connected clients
- 📈 **Live Bandwidth Table** - See download/upload per user instantly
- 📊 **Bandwidth Over Time** - Stacked graph showing total VPN traffic
- 🎯 **Quick Stats** - Total download, upload, and combined bandwidth

### **System Resources**
- 💪 CPU Load & Temperature
- 🧠 RAM Usage
- 💾 Storage Status
- ⏱️ System Uptime
- 🟢 Device Health Status

### **Network Interfaces**
- 🔌 All interfaces bandwidth overview
- Clean table with Download/Upload/Total per interface

---

## 🎯 Use Cases

Perfect for:
- **VPN Service Providers** - Monitor client bandwidth usage
- **IT Administrators** - Track remote worker connections
- **Home Labs** - Monitor OpenVPN/L2TP/PPTP/SSTP clients
- **MSPs** - Manage multiple Mikrotik VPN servers
- **Network Engineers** - Troubleshoot bandwidth issues

---

## ⚡ Quick Start (One Command)

### **Prerequisites**
- Docker & Docker Compose installed
- Mikrotik RouterOS device with SNMP enabled
- Linux/macOS/WSL terminal

### **Install & Run**

```bash
curl -fsSL https://raw.githubusercontent.com/IgorKha/Grafana-Mikrotik/master/setup.sh | bash
```

### **Interactive Setup (Recommended)**

```bash
curl -fsSL https://raw.githubusercontent.com/IgorKha/Grafana-Mikrotik/master/setup.sh | bash -s -- --config
```

This will:
1. Clone the repository
2. Ask for your Mikrotik IP address
3. Optionally change Grafana credentials
4. Start all services automatically

---

## 🐳 Manual Deployment

### **1. Clone Repository**

```bash
git clone https://github.com/IgorKha/Grafana-Mikrotik.git
cd Grafana-Mikrotik
```

### **2. Configure Mikrotik IP**

Edit `prometheus/prometheus.yml` and change the target IP:

```yaml
- job_name: Mikrotik
  static_configs:
    - targets:
      - 192.168.88.1  # ← Change to your Mikrotik IP
```

### **3. Start Services**

```bash
docker compose up -d
```

### **4. Access Dashboards**

| Service | URL | Credentials |
|---------|-----|-------------|
| Grafana | http://localhost:3000 | admin / mikrotik |
| Prometheus | http://localhost:9090 | - |

---

## 🔧 Mikrotik SNMP Configuration

### **Enable SNMP on Mikrotik**

```routeros
# Via Terminal
/snmp set enabled=yes
/snmp community set [find] addresses=0.0.0.0/0
```

**Or via WinBox:**
1. Go to **IP → SNMP**
2. Check **Enabled**
3. Set **Community** to `public`
4. Add allowed addresses (or `0.0.0.0/0` for testing)

### **Recommended SNMP Settings**

```routeros
/snmp set 
    enabled=yes 
    trap-community=public 
    trap-version=2
    
/snmp community set [find] \
    name=public \
    addresses=192.168.0.0/16 \
    security=authorized
```

---

## 📁 Dashboard Files

| Dashboard | Description |
|-----------|-------------|
| `Mikrotik-VPN-Bandwidth-Monitor.json` | **NEW** - VPN-focused dashboard (recommended) |
| `Mikrotik-snmp-prometheus.json` | Original comprehensive dashboard |

### **Import Dashboard to Grafana**

1. Open Grafana (http://localhost:3000)
2. Go to **Dashboards → Import**
3. Upload the JSON file
4. Select Prometheus datasource
5. Click **Import**

Or use Grafana Cloud:
- Dashboard ID: **14420**
- URL: https://grafana.com/grafana/dashboards/14420

---

## 🛠️ Script Commands

The `setup.sh` script supports these options:

```bash
# Interactive configuration
bash setup.sh --config

# Stop all containers
bash setup.sh --stop

# Show help
bash setup.sh --help
```

---

## 🔍 Troubleshooting

### **No Data Showing in Dashboard**

1. **Check SNMP is enabled** on Mikrotik
2. **Verify IP address** in `prometheus/prometheus.yml`
3. **Check SNMP exporter logs**:
   ```bash
   docker logs mk_snmp_exporter
   ```
4. **Test SNMP connectivity**:
   ```bash
   docker exec mk_snmp_exporter wget -qO- http://localhost:9116/snmp?target=YOUR_MIKROTIK_IP
   ```

### **VPN Users Not Appearing**

The dashboard filters interfaces by name pattern. If your VPN interfaces use custom names, edit the query:

1. Open the panel in Grafana
2. Edit the query
3. Modify the `ifName` regex pattern:
   ```promql
   ifName=~"(?i).*ovpn.*|.*l2tp.*|.*pptp.*|.*sstp.*|.*ppp.*|.*vpn.*"
   ```

### **Prometheus Targets Down**

1. Check SNMP exporter is running:
   ```bash
   docker ps | grep snmp
   ```
2. Verify network connectivity:
   ```bash
   docker exec mk_prometheus wget -qO- http://mk_snmp_exporter:9116/metrics
   ```

### **Grafana Login Issues**

Reset credentials in `.grafana` file:
```bash
GF_SECURITY_ADMIN_USER=admin
GF_SECURITY_ADMIN_PASSWORD=mikrotik
```
Then restart: `docker compose restart grafana`

---

## 📊 Prometheus Metrics Available

| Metric | Description |
|--------|-------------|
| `ifHCInOctets` | Interface download bytes |
| `ifHCOutOctets` | Interface upload bytes |
| `hrProcessorLoad` | CPU load percentage |
| `hrStorageUsed` | Storage/RAM used |
| `hrStorageSize` | Storage/RAM total |
| `mtxrHlProcessorTemperature` | CPU temperature |
| `sysUpTime` | System uptime |
| `ifOperStatus` | Interface status (up/down) |

---

## 🔐 Security Considerations

### **SNMP Security**
- Change default community string from `public`
- Restrict SNMP access to specific IPs
- Use SNMPv3 for production (authentication + encryption)

### **Grafana Security**
- Change default admin password immediately
- Enable authentication (LDAP, OAuth, etc.)
- Use HTTPS in production

### **Docker Security**
- Don't expose ports publicly without firewall rules
- Use Docker networks for internal communication
- Keep containers updated

---

## 🏗️ Architecture

```
┌─────────────┐     ┌──────────────┐     ┌─────────────┐     ┌──────────┐
│  Mikrotik   │────▶│ SNMP Exporter│────▶│ Prometheus  │────▶│ Grafana  │
│  Router     │ SNMP│  (Port 9116) │     │ (Port 9090) │     │(Port 3000)│
└─────────────┘     └──────────────┘     └─────────────┘     └──────────┘
```

1. **Mikrotik** - Exposes metrics via SNMP
2. **SNMP Exporter** - Converts SNMP to Prometheus metrics
3. **Prometheus** - Scrapes and stores time-series data
4. **Grafana** - Visualizes data in dashboards

---

## 📝 Configuration Files

| File | Purpose |
|------|---------|
| `.env` | Docker environment (UID, GID) |
| `.grafana` | Grafana credentials |
| `.prometheus` | Mikrotik IP configuration |
| `docker-compose.yml` | Service definitions |
| `prometheus/prometheus.yml` | Prometheus scrape config |
| `snmp/snmp.yml` | SNMP exporter configuration |

---

## 🎨 Dashboard Features

### **VPN User Bandwidth Table**
- Real-time bandwidth per user
- Color-coded thresholds (green → yellow → red)
- Sorted by total bandwidth (highest first)
- Download/Upload/Total columns

### **Stacked Bandwidth Graph**
- See total VPN traffic at a glance
- Individual user breakdown
- Download/upload separation
- Mean and max statistics

### **System Resource Gauges**
- CPU Load (warning at 60%, critical at 85%)
- RAM Usage (warning at 70%, critical at 90%)
- CPU Temperature (warning at 55°C, critical at 70°C)

---

## 🔄 Updates

### **Update from Previous Version**

```bash
cd Grafana-Mikrotik
git pull
docker compose down
docker compose up -d
```

### **Import New Dashboard**

1. Download `Mikrotik-VPN-Bandwidth-Monitor.json`
2. Import to Grafana (Dashboards → Import)
3. Select your Prometheus datasource

---

## 🤝 Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## ☕ Support

If you find this project useful, consider supporting:

[![Donate using Liberapay](https://liberapay.com/assets/widgets/donate.svg)](https://liberapay.com/~1772367/donate)

---

## 🔗 Links

- **GitHub**: https://github.com/IgorKha/Grafana-Mikrotik
- **Grafana Dashboard**: https://grafana.com/grafana/dashboards/14420
- **Mikrotik**: https://mikrotik.com
- **Grafana**: https://grafana.com
- **Prometheus**: https://prometheus.io
- **SNMP Exporter**: https://github.com/prometheus/snmp_exporter

---

## 📧 Contact

- **Issues**: https://github.com/IgorKha/Grafana-Mikrotik/issues
- **Discussions**: https://github.com/IgorKha/Grafana-Mikrotik/discussions

---

<div align="center">

**Made with ❤️ for the Mikrotik Community**

⭐ Star this repo if you find it useful!

</div>
