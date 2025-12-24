# Mac Screen Sharing Setup for Cross-Platform Access

This guide configures your Mac for screen sharing across your local network using **Apple Screen Sharing** and **VNC**. The setup enables discovery and connections from:

- **Mac computers** (via native Screen Sharing and Bonjour discovery)
- **Windows computers** (via VNC clients like RealVNC, TightVNC)
- **Linux computers** (via VNC clients like Remmina, TigerVNC)

## Required macOS Settings

| Service               | Purpose                           |
| --------------------- | --------------------------------- |
| **File Sharing**      | Network discovery and file access |
| **Remote Management** | Apple Remote Desktop + VNC access |
| **Screen Sharing**    | Native Mac-to-Mac sharing         |

## Quick Start

```bash
# Make the script executable
chmod +x setup-screenshare.sh

# Run the setup (requires administrator privileges)
sudo ./setup-screenshare.sh
```

## Manual Setup (via System Settings)

If you prefer to configure manually:

### Step 1: Open Sharing Settings

1. Open **System Settings** (System Preferences on older macOS)
2. Go to **General** → **Sharing**

### Step 2: Enable Required Services

Enable the following three services:

| Service               | Status | Purpose                                           |
| --------------------- | ------ | ------------------------------------------------- |
| **File Sharing**      | ✅ On  | Enables SMB/AFP file access and network discovery |
| **Remote Management** | ✅ On  | Enables Apple Remote Desktop and VNC access       |
| **Screen Sharing**    | ✅ On  | Enables native Mac Screen Sharing via Bonjour     |

> **Note:** Remote Management supersedes Screen Sharing for VNC functionality. If Remote Management is enabled, Screen Sharing settings are inherited from Remote Management configuration.

### Step 3: Configure Remote Management

1. Click the **(i)** info button next to **Remote Management**
2. **Allow access for:** Choose "All users" or select specific users
3. Click **Options...** and enable:
   - ✅ Observe
   - ✅ Control
   - ✅ Show when being observed (optional, for privacy notification)
4. Click **Computer Settings...**
5. Check **"VNC viewers may control screen with password"**
6. Set a VNC password (required for Windows/Linux clients)
7. Click **OK**

### Step 4: Note Your Connection Details

Your Mac displays connection information:

- **Screen Sharing: On** with your computer's address
- Example: `vnc://192.168.1.100` or `vnc://YourMac.local`

## Connecting from Different Platforms

### From Another Mac

**Method 1: Finder Network Discovery**

1. Open **Finder**
2. Press `Cmd + Shift + K` or go to **Go → Network**
3. Your Mac should appear in the network browser
4. Double-click and select **Share Screen**
5. Enter your Mac login credentials when prompted

**Method 2: Direct Connection**

1. Open **Screen Sharing.app** (in `/System/Library/CoreServices/Applications/`)
2. Enter: `vnc://192.168.1.xxx` (replace with actual IP)
3. Or enter: `vnc://YourComputerName.local`
4. Authenticate with Mac login credentials

**Method 3: Spotlight**

1. Press `Cmd + Space` to open Spotlight
2. Type `vnc://192.168.1.xxx`
3. Press Enter to open Screen Sharing

### From Windows

**Recommended VNC Clients:**

- [RealVNC Viewer](https://www.realvnc.com/en/connect/download/viewer/) (free)
- [TightVNC](https://www.tightvnc.com/)
- [UltraVNC](https://uvnc.com/)

**Connection Steps:**

1. Download and install a VNC client
2. Open the VNC client
3. Enter the connection address: `192.168.1.xxx:5900`
4. When prompted, enter the VNC password you configured
5. You may then be prompted for Mac login credentials

### From Linux

**Recommended VNC Clients:**

**Remmina** (most popular):

```bash
# Ubuntu/Debian
sudo apt install remmina remmina-plugin-vnc

# Fedora
sudo dnf install remmina remmina-plugins-vnc

# Arch
sudo pacman -S remmina
```

**Vinagre** (GNOME):

```bash
sudo apt install vinagre
```

**TigerVNC**:

```bash
sudo apt install tigervnc-viewer
```

**Connection Steps:**

1. Open your VNC client
2. Create a new connection:
   - Protocol: VNC
   - Server: `192.168.1.xxx`
   - Port: `5900`
3. Enter the VNC password when prompted
4. Enter Mac login credentials if requested

## Finding Your Mac's IP Address

Run any of these commands in Terminal:

```bash
# Primary method
ipconfig getifaddr en0

# Alternative (shows all interfaces)
ifconfig | grep "inet " | grep -v 127.0.0.1

# Network utility method
networksetup -getinfo Wi-Fi
```

Or check in System Settings → Wi-Fi → Details → TCP/IP

## Ports and Protocols

| Service              | Port | Protocol | Used By       |
| -------------------- | ---- | -------- | ------------- |
| Screen Sharing (VNC) | 5900 | TCP      | All platforms |
| Bonjour/mDNS         | 5353 | UDP      | Mac discovery |
| Apple Remote Desktop | 3283 | TCP/UDP  | Mac ARD       |

## Troubleshooting

### Mac Not Discoverable in Finder

1. Ensure both Macs are on the same network/subnet
2. Check that Screen Sharing is enabled in System Settings
3. Verify firewall isn't blocking connections:
   ```bash
   sudo /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate
   ```

### VNC Connection Refused

1. Verify Screen Sharing is enabled
2. Check the VNC port is listening:
   ```bash
   lsof -i :5900
   ```
3. Ensure firewall allows VNC:
   ```bash
   sudo /usr/libexec/ApplicationFirewall/socketfilterfw --listapps
   ```

### "Authentication Failed" Errors

**For Mac clients:** Use your Mac login credentials (username and password)

**For Windows/Linux VNC clients:** Use the VNC password you set in Computer Settings

### Screen Sharing Grayed Out

On macOS Ventura and later, you may need to:

1. Go to System Settings → Privacy & Security → Screen Recording
2. Ensure relevant apps have permission

### Slow Performance

1. Reduce color depth in VNC client settings
2. Use compression if available
3. Connect via Ethernet instead of Wi-Fi
4. Close unnecessary applications

## Security Recommendations

### Network Security

- Only enable Screen Sharing on trusted networks
- Disable when not in use
- Consider using a VPN for remote access over the internet

### Password Security

- Use a strong, unique VNC password
- Different from your Mac login password
- At least 8 characters with mixed case and numbers

### Access Control

Instead of "All users," limit access to specific users:

```bash
# List current access settings
sudo /System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart -agent -settings

# Configure for specific users only
sudo /System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart \
    -configure -allowAccessFor -specifiedUsers \
    -configure -users yourusername -access -on -privs -all
```

## Command-Line Reference

### Enable Screen Sharing

```bash
sudo /System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart \
    -activate \
    -configure -allowAccessFor -allUsers \
    -configure -clientopts -setvnclegacy -vnclegacy yes \
    -restart -agent -privs -all
```

### Set VNC Password

```bash
sudo /System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart \
    -configure -clientopts -setvncpw -vncpw "yourpassword"
```

### Disable Screen Sharing

```bash
sudo /System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart \
    -deactivate -configure -access -off
```

### Check Status

```bash
# Check if service is running
/System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart \
    -agent -settings

# Check if port is listening
lsof -i :5900 -sTCP:LISTEN
```

## Alternative: Using SSH Tunnel for Secure VNC

For secure remote access over untrusted networks:

```bash
# On the client machine, create SSH tunnel
ssh -L 5901:localhost:5900 username@your-mac-ip

# Then connect VNC client to localhost:5901
```

## Additional Resources

- [Apple Support: Share the screen of another Mac](https://support.apple.com/guide/mac-help/share-the-screen-of-another-mac-mh14066/mac)
- [Apple Remote Desktop Administrator's Guide](https://support.apple.com/guide/remote-desktop/welcome/mac)
