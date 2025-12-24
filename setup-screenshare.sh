#!/bin/bash

# =============================================================================
# Mac Screen Sharing Setup Script
# =============================================================================
# Configures macOS for cross-platform screen sharing via:
# - File Sharing (network discovery)
# - Remote Management (Apple Remote Desktop + VNC)
# - Screen Sharing (native Mac-to-Mac via Bonjour)
# 
# Compatible with: Apple Screen Sharing, VNC clients (RealVNC, TightVNC, etc.)
# Requirements: macOS, Administrator privileges
# Note: On macOS Ventura+, services must be enabled in System Settings
# =============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

print_header() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

# Check if running as root
check_sudo() {
    if [[ $EUID -ne 0 ]]; then
        print_error "This script must be run with sudo"
        echo "Usage: sudo $0"
        exit 1
    fi
}

# Get the current user (the one who invoked sudo)
get_current_user() {
    if [[ -n "$SUDO_USER" ]]; then
        echo "$SUDO_USER"
    else
        whoami
    fi
}

# Get local IP address
get_local_ip() {
    ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "Unable to determine"
}

# Get computer name
get_computer_name() {
    scutil --get ComputerName 2>/dev/null || hostname
}

# Get macOS version
get_macos_version() {
    sw_vers -productVersion
}

# Check if macOS is Ventura or later (13.0+)
is_ventura_or_later() {
    local version=$(sw_vers -productVersion)
    local major=$(echo "$version" | cut -d. -f1)
    [[ $major -ge 13 ]]
}

# Check if Screen Sharing is enabled in System Settings
check_screen_sharing_enabled() {
    # Check if the Screen Sharing launchd job is loaded
    if launchctl print system/com.apple.screensharing 2>/dev/null | grep -q "state = running"; then
        return 0
    fi
    
    # Alternative check via defaults
    if defaults read /var/db/launchd.db/com.apple.launchd/overrides.plist com.apple.screensharing 2>/dev/null | grep -q "Disabled = 0"; then
        return 0
    fi
    
    # Check if VNC port is listening
    if lsof -i :5900 -sTCP:LISTEN &>/dev/null; then
        return 0
    fi
    
    return 1
}

# Open System Settings to Screen Sharing
open_system_settings() {
    print_header "Opening System Settings"
    
    if is_ventura_or_later; then
        echo ""
        echo -e "${CYAN}Opening System Settings → General → Sharing...${NC}"
        echo ""
        
        # Open System Settings to Sharing pane
        sudo -u "$(get_current_user)" open "x-apple.systempreferences:com.apple.Sharing-Settings.extension"
        
        echo ""
        echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "${YELLOW}  MANUAL STEPS REQUIRED:${NC}"
        echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo ""
        echo "  Enable these three services:"
        echo ""
        echo "  ${GREEN}1. File Sharing${NC} → Toggle ON"
        echo "     (Enables network discovery and file access)"
        echo ""
        echo "  ${GREEN}2. Remote Management${NC} → Toggle ON"
        echo "     • Click (i) info button"
        echo "     • Allow access for: All users (or specific users)"
        echo "     • Click 'Options...' and enable Observe + Control"
        echo "     • Click 'Computer Settings...'"
        echo "     • Check 'VNC viewers may control screen with password'"
        echo "     • Set a VNC password for Windows/Linux clients"
        echo "     • Click 'OK'"
        echo ""
        echo "  ${GREEN}3. Screen Sharing${NC} → Toggle ON"
        echo "     (Enables native Mac-to-Mac screen sharing)"
        echo ""
        echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo ""
    else
        # For older macOS versions
        sudo -u "$(get_current_user)" open "/System/Library/PreferencePanes/SharingPref.prefPane"
        
        echo ""
        echo "Please enable 'Screen Sharing' in System Preferences."
        echo ""
    fi
}

# Wait for user to enable Screen Sharing
wait_for_screen_sharing() {
    echo ""
    read -p "Press ENTER after you've enabled Screen Sharing in System Settings..."
    echo ""
    
    # Verify it's enabled
    sleep 2  # Give the system a moment
    
    if check_screen_sharing_enabled; then
        print_success "Screen Sharing is now enabled!"
        return 0
    else
        print_warning "Screen Sharing doesn't appear to be enabled yet."
        echo ""
        read -p "Try again? (y/n): " try_again
        if [[ "$try_again" == "y" || "$try_again" == "Y" ]]; then
            wait_for_screen_sharing
        fi
    fi
}

# Configure VNC password via defaults (alternative method)
configure_vnc_password_defaults() {
    print_header "Configuring VNC Access"
    
    echo ""
    echo "Setting up VNC password for Windows/Linux clients..."
    echo ""
    
    while true; do
        read -s -p "Enter VNC password (min 6 characters): " vnc_password
        echo ""
        
        if [[ ${#vnc_password} -lt 6 ]]; then
            print_warning "Password must be at least 6 characters"
            continue
        fi
        
        read -s -p "Confirm VNC password: " vnc_password_confirm
        echo ""
        
        if [[ "$vnc_password" != "$vnc_password_confirm" ]]; then
            print_warning "Passwords do not match. Try again."
            continue
        fi
        
        break
    done
    
    # Try kickstart if available and working
    if /System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart \
        -configure -clientopts -setvnclegacy -vnclegacy yes \
        -configure -clientopts -setvncpw -vncpw "$vnc_password" 2>/dev/null; then
        print_success "VNC password configured via Remote Management"
    else
        # Alternative: Set via defaults (requires Screen Sharing to be enabled first)
        print_info "Using alternative method to set VNC password..."
        
        # The VNC password is stored encrypted - this is a simplified approach
        # For full functionality, the GUI method is recommended
        print_warning "VNC password should be set through System Settings → Screen Sharing → Computer Settings"
    fi
}

# Configure firewall
configure_firewall() {
    print_header "Configuring Firewall"
    
    # Check if firewall is enabled
    firewall_status=$(/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate 2>/dev/null || echo "")
    
    if echo "$firewall_status" | grep -q "enabled"; then
        print_info "Firewall is enabled. Configuring exceptions..."
        
        # Allow Screen Sharing through firewall
        /usr/libexec/ApplicationFirewall/socketfilterfw --add /System/Library/CoreServices/Screen\ Sharing.app 2>/dev/null || true
        /usr/libexec/ApplicationFirewall/socketfilterfw --unblockapp /System/Library/CoreServices/Screen\ Sharing.app 2>/dev/null || true
        
        print_success "Firewall configured for Screen Sharing"
    else
        print_info "Firewall is disabled or status unknown. No configuration needed."
    fi
}

# Verify services are running
verify_services() {
    print_header "Verifying Configuration"
    
    echo ""
    
    # Check if Screen Sharing is enabled
    if check_screen_sharing_enabled; then
        print_success "Screen Sharing is active"
    else
        print_warning "Screen Sharing may not be fully active"
    fi
    
    # Check if VNC port is listening
    sleep 1
    if lsof -i :5900 -sTCP:LISTEN &>/dev/null; then
        print_success "VNC port 5900 is listening"
    else
        print_warning "VNC port 5900 not yet listening (may take a moment)"
    fi
    
    # Check Bonjour registration
    if dns-sd -B _rfb._tcp local 2>&1 | timeout 2 head -n 5 | grep -q "$(get_computer_name)" 2>/dev/null; then
        print_success "Bonjour/mDNS registration active"
    else
        print_info "Bonjour discovery should be automatic when Screen Sharing is enabled"
    fi
}

# Display connection information
display_connection_info() {
    local_ip=$(get_local_ip)
    computer_name=$(get_computer_name)
    current_user=$(get_current_user)
    macos_version=$(get_macos_version)
    
    print_header "Connection Information"
    
    echo ""
    echo -e "${GREEN}Your Mac is configured for screen sharing!${NC}"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo -e "${YELLOW}Computer Name:${NC} $computer_name"
    echo -e "${YELLOW}Local IP:${NC}      $local_ip"
    echo -e "${YELLOW}VNC Port:${NC}      5900"
    echo -e "${YELLOW}macOS Version:${NC} $macos_version"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo -e "${CYAN}FOR MAC CLIENTS:${NC}"
    echo ""
    echo "  ${GREEN}Option 1: Finder Network Discovery${NC}"
    echo "    1. Open Finder"
    echo "    2. Press Cmd+Shift+K (or Go → Network)"
    echo "    3. Your Mac '$computer_name' should appear"
    echo "    4. Double-click → Share Screen"
    echo ""
    echo "  ${GREEN}Option 2: Direct Connection${NC}"
    echo "    • Open: vnc://$local_ip"
    echo "    • Or:   vnc://$computer_name.local"
    echo ""
    echo "  ${GREEN}Authentication:${NC} Use your Mac login credentials"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo -e "${CYAN}FOR WINDOWS CLIENTS:${NC}"
    echo ""
    echo "  Recommended apps: RealVNC Viewer, TightVNC, UltraVNC"
    echo ""
    echo "  1. Install a VNC client"
    echo "  2. Connect to: ${GREEN}$local_ip:5900${NC}"
    echo "  3. Enter VNC password when prompted"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo -e "${CYAN}FOR LINUX CLIENTS:${NC}"
    echo ""
    echo "  Recommended apps: Remmina, Vinagre, TigerVNC"
    echo ""
    echo "  Install Remmina:"
    echo "    Ubuntu/Debian: sudo apt install remmina remmina-plugin-vnc"
    echo "    Fedora:        sudo dnf install remmina"
    echo ""
    echo "  1. Open VNC client"
    echo "  2. Connect to: ${GREEN}$local_ip:5900${NC}"
    echo "  3. Enter VNC password when prompted"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo -e "${YELLOW}QUICK TEST:${NC}"
    echo "  From another device, try connecting to: ${GREEN}vnc://$local_ip${NC}"
    echo ""
}

# Full setup flow
full_setup() {
    print_header "Mac Screen Sharing Setup"
    
    echo ""
    echo "macOS Version: $(get_macos_version)"
    echo ""
    
    # Check if already enabled
    if check_screen_sharing_enabled; then
        print_success "Screen Sharing is already enabled!"
        echo ""
        read -p "Would you like to verify settings and show connection info? (y/n): " show_info
        if [[ "$show_info" == "y" || "$show_info" == "Y" ]]; then
            configure_firewall
            verify_services
            display_connection_info
        fi
        return
    fi
    
    # Need to enable via System Settings
    print_info "Screen Sharing needs to be enabled in System Settings"
    echo ""
    
    if is_ventura_or_later; then
        print_warning "macOS Ventura and later require manual enablement for security."
        echo ""
    fi
    
    read -p "Open System Settings now? (y/n): " open_settings
    
    if [[ "$open_settings" == "y" || "$open_settings" == "Y" ]]; then
        open_system_settings
        wait_for_screen_sharing
        configure_firewall
        verify_services
        display_connection_info
    else
        echo ""
        echo "To enable manually:"
        echo "  1. Open System Settings → General → Sharing"
        echo "  2. Enable File Sharing"
        echo "  3. Enable Remote Management (configure VNC in Options)"
        echo "  4. Enable Screen Sharing"
        echo ""
    fi
}

# Check current status
check_status() {
    print_header "Current Status"
    
    echo ""
    echo "macOS Version: $(get_macos_version)"
    echo ""
    
    # Screen Sharing status
    if check_screen_sharing_enabled; then
        print_success "Screen Sharing: Enabled"
    else
        print_info "Screen Sharing: Not enabled"
    fi
    
    # Check VNC port
    if lsof -i :5900 -sTCP:LISTEN &>/dev/null; then
        print_success "VNC Port 5900: Listening"
    else
        print_info "VNC Port 5900: Not listening"
    fi
    
    # Check firewall
    firewall_status=$(/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate 2>/dev/null || echo "unknown")
    echo ""
    echo "Firewall: $firewall_status"
    
    # Network info
    echo ""
    echo "Network Information:"
    echo "  Computer Name: $(get_computer_name)"
    echo "  Local IP: $(get_local_ip)"
    echo "  Hostname: $(hostname)"
}

# Disable Screen Sharing
disable_screen_sharing() {
    print_header "Disable Screen Sharing"
    
    echo ""
    print_info "To disable Screen Sharing:"
    echo ""
    echo "  1. Open System Settings"
    echo "  2. Go to General → Sharing"
    echo "  3. Toggle OFF 'Screen Sharing'"
    echo ""
    
    read -p "Open System Settings now? (y/n): " open_settings
    if [[ "$open_settings" == "y" || "$open_settings" == "Y" ]]; then
        sudo -u "$(get_current_user)" open "x-apple.systempreferences:com.apple.Sharing-Settings.extension"
    fi
}

# Main menu
show_menu() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "           Mac Screen Sharing Setup"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "  1) Setup Screen Sharing (Guided)"
    echo "  2) Open System Settings (Sharing)"
    echo "  3) Configure Firewall"
    echo "  4) Show Connection Info"
    echo "  5) Check Status"
    echo "  6) Disable Screen Sharing"
    echo "  7) Exit"
    echo ""
    read -p "Select an option [1-7]: " choice
    
    case $choice in
        1)
            full_setup
            ;;
        2)
            open_system_settings
            wait_for_screen_sharing
            verify_services
            display_connection_info
            ;;
        3)
            configure_firewall
            ;;
        4)
            display_connection_info
            ;;
        5)
            check_status
            ;;
        6)
            disable_screen_sharing
            ;;
        7)
            echo "Exiting..."
            exit 0
            ;;
        *)
            print_error "Invalid option"
            show_menu
            ;;
    esac
}

# Run
main() {
    check_sudo
    
    # If arguments provided, run non-interactively
    if [[ $# -gt 0 ]]; then
        case "$1" in
            --setup)
                full_setup
                ;;
            --status)
                check_status
                ;;
            --info)
                display_connection_info
                ;;
            --open-settings)
                open_system_settings
                ;;
            *)
                echo "Usage: sudo $0 [--setup|--status|--info|--open-settings]"
                echo "  Or run without arguments for interactive menu"
                exit 1
                ;;
        esac
    else
        show_menu
    fi
}

main "$@"
