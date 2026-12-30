# Raspberry Pi Monitor

A lightweight, neon-styled web dashboard for monitoring Raspberry Pi CPU, temperature, throttling, RAM, disk I/O, and Wi-Fi stats. Compatible with Raspberry Pi OS Bullseye, Bookworm, and Trixie.

## Install

```bash
git clone https://github.com/YOUR_USERNAME/Raspberry-Pi-Monitor.git
cd Raspberry-Pi-Monitor
chmod +x install.sh uninstall.sh
./install.sh
```

Once installed, open `http://<your-pi-ip>:5000` in any browser on your local network.

## Update

```bash
cd Raspberry-Pi-Monitor
git pull
./install.sh
```

## Uninstall

```bash
cd Raspberry-Pi-Monitor
./uninstall.sh
```
