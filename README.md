# Dynu Smart DDNS Daemon

A lightweight, zero-dependency Dynamic DNS daemon with **Smart-Skip** caching and systemd automation. Automatically keeps your [Dynu](https://www.dynu.com/) hostname synchronized with your machine's current IP address across reboots and DHCP renewals.

---

## 🚀 What This Enables

When machines operate in university campuses, research labs, office networks, or home setups with dynamic DHCP, IP addresses can change unpredictably. By binding a persistent hostname (e.g., `my-robot.freeddns.org`) to your machine, this daemon unlocks:

* 🔑 **Unattended Remote SSH**: Connect to your machine anytime via `ssh user@my-robot.freeddns.org`, even right after a power outage before any user logs in.
* 🤖 **Edge Robotics & Headless Systems**: Robots, Raspberry Pis, or Jetson boards automatically report their new IP upon boot without needing a screen or keyboard.
* 🌐 **Self-Hosted Web Services & Dashboards**: Host local development servers, JupyterLab, ROS 2 Foxglove/Webviz bridges, or REST APIs reachable via a memorable address.
* 📁 **Secure File Sharing**: SFTP, Samba, WebDAV, or Nextcloud instances remain accessible under a consistent domain.
* 🔄 **Reverse Tunnels & VPNs**: Use your domain as an endpoint for reverse SSH tunnels, WireGuard, or external port forwards.

---

## ✨ Features

* **🧠 Smart-Skip Caching**: Caches the last known IP locally. If your IP has not changed, the script exits immediately (in ~5ms) without making outbound HTTP calls or spamming logs.
* **⚡ Ultra-Lightweight & Zero Dependencies**: Built with POSIX-compliant Bash and standard Linux utilities (`curl`, `ip`). No Python, Node.js, or Docker required.
* **🛡️ Least-Privilege Execution**: The daemon runs under an unprivileged user account. Root is never used during normal execution.
* **⏱️ Configurable Fast Propagation**: Supports short TTLs (e.g., 60 seconds) for rapid DNS updates across resolvers.
* **🔌 Boot-Persistent & Unattended**: Managed by a systemd timer that fires 30 seconds after boot and periodically (e.g., every 1 hour) thereafter.
* **📂 Self-Contained & Clean**: Keeps credentials (`.env`), cache (`.last_ip`), and logs (`ddns.log`) strictly inside its own folder. Easily gitignored or wiped clean.

---

## 🛠️ Architecture

```mermaid
graph TD
    A[PC Boots or 1-Hr Timer Fires] --> B["update.sh (runs as standard user)"]
    B --> C["Read current IP from network interface (ip -4 addr)"]
    C --> D{Current IP == .last_ip?}
    D -- "Yes (Unchanged)" --> E["Smart Skip: Exit immediately (0 network calls)"]
    D -- "No or First Run" --> F["POST to Dynu REST API v2"]
    F --> G["Update .last_ip cache"]
    G --> H["Append entry to ddns.log"]
```

---

## 📋 Prerequisites

1. A free account on [Dynu](https://www.dynu.com/).
2. A free DDNS domain added in your Dynu control panel (e.g., `myhost.freeddns.org`).
3. An **API Key** generated from [Dynu API Credentials](https://www.dynu.com/en-US/ControlPanel/APICredentials).
4. A Linux system with `systemd` and `curl`.

---

## 📦 Installation & Setup

### 1. Configure Credentials

Copy the sample environment file:

```bash
cp .env.example .env
chmod 600 .env
```

Edit `.env` with your favorite editor:

```ini
DYNU_API_KEY="your_api_key_here"
DYNU_DOMAIN_ID="12345678"
DYNU_HOSTNAME="myhost.freeddns.org"
NETWORK_INTERFACE="enp1s0"
DYNU_TTL=120
```

> **Tip**: To find your `DYNU_DOMAIN_ID`, run:
>
> ```bash
> curl -s -X GET "https://api.dynu.com/v2/dns" -H "API-Key: YOUR_API_KEY"
> ```
>
> Look for the `"id"` field corresponding to your hostname.

### 2. Install and Start the Service

Run the installer with `sudo`. It automatically detects your user account and installs the systemd units:

```bash
sudo ./install.sh
```

That's it! The systemd timer is now active and will keep your domain updated automatically.

---

## 🔍 Monitoring & Logs

View activity and update history directly in the local log file:

```bash
# View all logs
cat ddns.log

# Monitor live updates
tail -f ddns.log
```

Check the systemd timer status:

```bash
systemctl status ddns-update.timer
```

---

## 🔄 Modifying Configuration

You **do not** need to reinstall or restart systemd when updating credentials or domain settings:

* **Editing `.env`** (e.g. updating API key, hostname, or domain ID):
  Changes take effect automatically on the next scheduled run because `update.sh` reads `.env` dynamically on each execution.
* **Smart-Skip & Forcing an Immediate Update**:
  Smart-Skip caches `${CURRENT_IP}@${DYNU_DOMAIN_ID}` in `.last_ip`, so changing `DYNU_DOMAIN_ID` automatically triggers an update on the next run. If you only changed `DYNU_API_KEY` or `DYNU_TTL` while your IP and Domain ID stayed the same, clear the local cache file to force an immediate update:

  ```bash
  rm -f .last_ip
  ./update.sh
  ```

* **When is reinstall needed?**
  You only need to re-run `sudo ./install.sh` if you:
  * Change the timer interval (e.g., from 1 hour to 30 minutes in `install.sh`).
  * Move the repository to a different folder path.

---

## 📄 License

This project is licensed under the [MIT License](LICENSE).
