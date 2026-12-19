# enterprise-multi-site-network

[![Status](https://img.shields.io/badge/status-complete-brightgreen)](#)
[![Platform](https://img.shields.io/badge/platform-Cisco%20IOS%20%7C%20OpenWrt-blue)](#)
[![License](https://img.shields.io/github/license/thienly1005/enterprise-multi-site-network?color=blue)](LICENSE)

A multi-site enterprise network built in GNS3, demonstrating scalable campus and branch design with high availability, policy-based IKEv2 IPsec VPN connectivity, centralized Linux network services, and failover validation. The network design and implementation are documented in depth through structured architecture tables, topology diagrams, and verification procedures.

## Table of Contents

1. [Overview](#1-overview)  
&nbsp;&nbsp;1.1 [Network Purpose and Scope](#11-network-purpose-and-scope)  
&nbsp;&nbsp;1.2 [Technologies and Skills Demonstrated](#12-technologies-and-skills-demonstrated)  
2. [Network Architecture and Design](#2-network-architecture-and-design)  
&nbsp;&nbsp;2.1 [IP Addressing Scheme](#21-ip-addressing-scheme)  
&nbsp;&nbsp;2.2 [Network Topology](#22-network-topology)  
&nbsp;&nbsp;2.3 [Device Inventory](#23-device-inventory)  
&nbsp;&nbsp;2.4 [VLAN Table](#24-vlan-table)  
&nbsp;&nbsp;2.5 [Interface and IP Assignments](#25-interface-and-ip-assignments)  
3. [Implementation](#3-implementation)  
&nbsp;&nbsp;3.1 [Edge Site and Perimeter Security](#31-edge-site-and-perimeter-security)  
&nbsp;&nbsp;3.2 [Main Site](#32-main-site)  
&nbsp;&nbsp;3.3 [Server Room and Centralized Services](#33-server-room-and-centralized-services)  
&nbsp;&nbsp;3.4 [Warehouse](#34-warehouse)  
&nbsp;&nbsp;3.5 [Remote Site](#35-remote-site)  
&nbsp;&nbsp;3.6 [Network Device Hardening](#36-network-device-hardening)  
&nbsp;&nbsp;3.7 [WAN and External Connectivity Simulation](#37-wan-and-external-connectivity-simulation)  
4. [Testing and Validation](#4-testing-and-validation)  
&nbsp;&nbsp;4.1 [Internal Host and Cross-VPN Connectivity](#41-internal-host-and-cross-vpn-connectivity)  
&nbsp;&nbsp;4.2 [OSPF Validation](#42-ospf-validation)  
&nbsp;&nbsp;4.3 [HSRP Failover Validation](#43-hsrp-failover-validation)  
&nbsp;&nbsp;4.4 [IPsec VPN and Firewall ACL Validation](#44-ipsec-vpn-and-firewall-acl-validation)  
5. [Appendices](#appendices)  
&nbsp;&nbsp;A. [Device Configuration Files](#a-device-configuration-files)  
&nbsp;&nbsp;B. [References](#b-references)  
&nbsp;&nbsp;C. [License](#c-license)  

## 1. Overview

### 1.1 Network Purpose and Scope

This project demonstrates a multi-site enterprise network architecture engineered for segmentation, high availability, and defense-in-depth security. The implementation combines hierarchical VLAN segmentation, LACP EtherChannel aggregation, Rapid PVST+ with a preferred root bridge on `SW-FLOOR-1`, OSPF dynamic routing, and HSRP first-hop redundancy with upstream interface tracking on Cisco IOS platforms. At the network perimeter, dual OpenWrt gateways establish a policy-based IKEv2/IPsec Site-to-Site VPN tunnel using strongSwan (`swanctl`) and enforce granular `fw4` (`nftables`) firewall rules, while a containerized Alpine Linux server (`HQ-Server`) provides centralized DNS, internal HTTP, and Syslog aggregation across both headquarters and branch locations.

Built and validated inside GNS3, this project mirrors real-world enterprise network engineering practices across routing, switching, Linux gateway administration, centralized service delivery, and structured operational documentation.

### 1.2 Technologies and Skills Demonstrated

This section highlights the core networking, security, and systems administration capabilities implemented across the topology.

#### Routing and Switching

- Variable Length Subnet Masking (VLSM) with `/30` point-to-point transit links, `/32` management loopbacks, and `/24` departmental VLANs
- Single-area Open Shortest Path First (OSPF Process `271`, Area `0`) with cost manipulation and `default-information originate`
- Hot Standby Router Protocol version 2 (HSRPv2) with preemption and Enhanced Object Tracking (`track 1`)
- Inter-VLAN routing via 802.1Q router-on-a-stick subinterfaces (`R1`, `R2`) and Layer 3 Switched Virtual Interfaces (`SW-EDGE`, `SW-WAREHOUSE`, `SW-REMOTE`)
- Layer 2 access and 802.1Q trunking with dedicated native/parking VLAN (`VLAN 99`)
- VLAN Trunking Protocol (VTP) set to `transparent` mode across all switches for safe local VLAN management
- EtherChannel with LACP (`active` mode) across distribution/floor switches (`Po1`, `Po2`, `Po3`)
- Rapid PVST+ with `SW-FLOOR-1` configured as root and `SW-FLOOR-2` as the secondary root for VLANs 20–60

#### Security

- Policy-based Site-to-Site IKEv2/IPsec VPN between `OPENWRT-MAIN` and `OPENWRT-REMOTE` via strongSwan (`swanctl`) using AES-256, SHA-256, ECP-384/MODP-2048, and Dead Peer Detection (DPD)
- Stateful firewall zone policies (`fw4`/`nftables`) on OpenWrt gateways with explicit NAT exemptions (`Exempt-NAT-*`) for inter-site VPN subnets
- Switchport security (`maximum 2`, `violation restrict`, sticky MAC learning, PortFast, and BPDU Guard)
- Unused switchports administratively shut down and parked in `VLAN 99` (`BLACKHOLE`)
- SSH version 2 enforced with AES-CTR ciphers and VTY/firewall ACLs restricting administrative access exclusively to NetAdmin subnets (`10.1.20.0/24` and `10.2.20.0/24`)
- Disabling of legacy and unnecessary services (Telnet, HTTP/HTTPS management servers, CDP, DTP)

> **Credential handling:** Public device configs intentionally omit Cisco local-user hashes, HSRP authentication strings, SNMPv2c communities, and the IPsec pre-shared key. Create unique local credentials before enabling management access, and add a fresh matching PSK locally on both VPN gateways before loading the tunnel. Previously published credentials must be treated as exposed and rotated; removing them from the current files does not remove them from Git history. Do not commit replacement credentials.

The `swanctl.conf` files contain connection parameters only. Before loading them, provision a newly generated matching PSK in each gateway's local `secrets` section (with the local and remote IDs appropriate to that gateway), then load credentials and connections with `swanctl`. Do not add the PSK to these tracked files.

#### Network Services

- Centralized DHCP server on `EDGE` with 10 scoped pools and cross-VPN DHCP relay (`ip helper-address 10.1.255.1`)
- Authoritative internal DNS (`corp.local`) and upstream recursive forwarding via `dnsmasq` on `HQ-Server`
- Internal HTTP web service hosted via `nginx` on `HQ-Server`
- Centralized Syslog collection over UDP port `514` via `rsyslog` on `HQ-Server` (`logging host 10.1.10.2`)
- Network Time Protocol (NTP) master (`stratum 2`) configured on `EDGE` (`10.1.255.1`)

#### Simulation and Validation

- GNS3 virtualization platform integrating Cisco IOU L2/L3 images, QEMU OpenWrt VMs, Docker Alpine Linux containers, and VPCS endpoints
- End-to-end verification of OSPF convergence, HSRP failover, cross-VPN DNS/DHCP/HTTP resolution, SSH ACL enforcement, and centralized log ingestion

## 2. Network Architecture and Design

### 2.1 IP Addressing Scheme

The network uses hierarchical private IPv4 addressing to separate headquarters segments, remote branch segments, point-to-point infrastructure links, and simulated WAN transit networks:

- **Point-to-Point Transit Links (`/30`):** Main Site infrastructure links are allocated from `172.16.1.0/30` through `172.16.1.24/30`, while the Remote Site gateway-to-switch transit link uses `172.16.2.0/30`.
- **Management Loopback (`/32`):** `EDGE` is assigned `10.1.255.1/32` (`Loopback0`) as a hardware-independent endpoint for DHCP relay (`ip helper-address`) and NTP synchronization.
- **Main Site User & Server VLANs (`10.1.0.0/16`):** Allocated `/24` subnets from `10.1.10.0/24` (Server Room), `10.1.20.0/24`–`10.1.60.0/24` (Main Office floors), and `10.1.70.0/24`–`10.1.80.0/24` (Warehouse).
- **Remote Site User VLANs (`10.2.0.0/16`):** Allocated `/24` subnets (`10.2.20.0/24`, `10.2.30.0/24`, and `10.2.70.0/24`) for branch operations.
- **Simulated WAN & Internet Uplinks:** The inter-site WAN segment (`SW-CLOUD`) uses `192.168.206.0/24` (`192.168.206.10` at HQ and `192.168.206.20` at Remote), while outbound internet uplinks (`SW-INET`) obtain dynamic addresses via DHCP.

### 2.2 Network Topology

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="topology-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="topology-light.png">
  <img alt="Network Topology Diagram" src="topology-light.png">
</picture>

### 2.3 Device Inventory

The following virtual appliances and container images were used in the GNS3 simulation environment:

| Device Type       | GNS3 Appliance       | Platform / Type | OS / Image Version                                           |
|-------------------|----------------------|:---------------:|--------------------------------------------------------------|
| Router            | Cisco IOU L3         | IOU             | `i86bi_linux-adventerprisek9-ms.156-3.M3a.bin` (IOS 15.6)    |
| Switch            | Cisco IOU L2         | IOU             | `i86bi_linux_12-adventerprisek9-ms.SSA.high_iron_20190423.bin` (IOS 15.2) |
| WAN / INET Switch | GNS3 Ethernet Switch | Built-in        | Layer 2 Switching Fabric (`SW-CLOUD`, `SW-INET`)             |
| VPN Gateway       | OpenWrt              | QEMU            | OpenWrt with strongSwan (`swanctl`) & `fw4` (`nftables`)     |
| Services Server   | Alpine Linux         | Docker          | Alpine Linux (`dnsmasq`, `nginx`, `rsyslog`)                 |
| End Host          | VPCS                 | GNS3 VM         | Virtual PC Simulator                                         |

### 2.4 VLAN Table

| Location    | VLAN | Name       | Network         | Default Gateway      |
|-------------|:----:|------------|:---------------:|:--------------------:|
| Server Room | 10   | SERVERS    | `10.1.10.0 /24` | `10.1.10.1` (`SW-EDGE`) |
| Main Site   | 20   | NETADMIN   | `10.1.20.0 /24` | `10.1.20.3` (HSRP VIP) |
|             | 30   | SALES      | `10.1.30.0 /24` | `10.1.30.3` (HSRP VIP) |
|             | 40   | MARKETING  | `10.1.40.0 /24` | `10.1.40.3` (HSRP VIP) |
|             | 50   | ACCOUNTING | `10.1.50.0 /24` | `10.1.50.3` (HSRP VIP) |
|             | 60   | MANAGEMENT | `10.1.60.0 /24` | `10.1.60.3` (HSRP VIP) |
| Warehouse   | 70   | SHIPPING   | `10.1.70.0 /24` | `10.1.70.1` (`SW-WAREHOUSE`) |
|             | 80   | RECEIVING  | `10.1.80.0 /24` | `10.1.80.1` (`SW-WAREHOUSE`) |
| Remote Site | 20   | NETADMIN   | `10.2.20.0 /24` | `10.2.20.1` (`SW-REMOTE`) |
|             | 30   | SALES      | `10.2.30.0 /24` | `10.2.30.1` (`SW-REMOTE`) |
|             | 70   | SHIPPING   | `10.2.70.0 /24` | `10.2.70.1` (`SW-REMOTE`) |
| All Sites   | 99   | BLACKHOLE  | Unassigned      | N/A (Unused / Native Trunk) |

### 2.5 Interface and IP Assignments

| Device          | Interface | Description                              | Address              |
|-----------------|-----------|------------------------------------------|:--------------------:|
| SW-CLOUD        | Et0/1     | Link to `OPENWRT-MAIN` (`eth1`)          | Layer 2 (`192.168.206.0/24`) |
|                 | Et1/0     | Link to `OPENWRT-REMOTE` (`eth1`)        | Layer 2 (`192.168.206.0/24`) |
| SW-INET         | Et1       | Internet Uplink for `OPENWRT-MAIN` (`eth2`) | Layer 2 (External NAT) |
|                 | Et2       | Internet Uplink for `OPENWRT-REMOTE` (`eth2`) | Layer 2 (External NAT) |
| OPENWRT-MAIN    | eth0      | LAN Bridge (`br-lan`) to `EDGE` (`Et0/2`) | `172.16.1.1 /30`    |
|                 | eth1      | WAN Interface to `SW-CLOUD` (`Et0/1`)    | `192.168.206.10 /24` |
|                 | eth2      | Internet Interface (`wan_inet`) to `SW-INET` | `DHCP`           |
| EDGE            | Lo0       | Central Management & Services Loopback   | `10.1.255.1 /32`     |
|                 | Et0/0     | Link to `R1` (`Et0/0`)                   | `172.16.1.6 /30`     |
|                 | Et0/1     | Link to `R2` (`Et0/0`)                   | `172.16.1.10 /30`    |
|                 | Et0/2     | Link to `OPENWRT-MAIN` (`eth0`)          | `172.16.1.2 /30`     |
|                 | Et0/3     | Link to `SW-EDGE` (`Et0/0`)              | `172.16.1.14 /30`    |
| R1              | Et0/0     | Link to `EDGE` (`Et0/0`)                 | `172.16.1.5 /30`     |
|                 | Et0/1     | Link to `R2` (`Et0/1`)                   | `172.16.1.17 /30`    |
|                 | Et0/2     | Link to `SW-WAREHOUSE` (`Et0/0`)         | `172.16.1.21 /30`    |
|                 | Et0/3     | 802.1Q Trunk Link to `SW-FLOOR-1` (`Et0/1`) | `N/A`             |
|                 | Et0/3.20  | NetAdmin VLAN 20 Gateway (HSRP Standby)  | `10.1.20.2 /24`      |
|                 | Et0/3.30  | Sales VLAN 30 Gateway (HSRP Standby)     | `10.1.30.2 /24`      |
|                 | Et0/3.40  | Marketing VLAN 40 Gateway (HSRP Standby) | `10.1.40.2 /24`      |
|                 | Et0/3.50  | Accounting VLAN 50 Gateway (HSRP Standby) | `10.1.50.2 /24`     |
|                 | Et0/3.60  | Management VLAN 60 Gateway (HSRP Standby) | `10.1.60.2 /24`     |
| R2              | Et0/0     | Link to `EDGE` (`Et0/1`)                 | `172.16.1.9 /30`     |
|                 | Et0/1     | Link to `R1` (`Et0/1`)                   | `172.16.1.18 /30`    |
|                 | Et0/2     | 802.1Q Trunk Link to `SW-FLOOR-1` (`Et0/0`) | `N/A`             |
|                 | Et0/2.20  | NetAdmin VLAN 20 Gateway (HSRP Active)   | `10.1.20.1 /24`      |
|                 | Et0/2.30  | Sales VLAN 30 Gateway (HSRP Active)      | `10.1.30.1 /24`      |
|                 | Et0/2.40  | Marketing VLAN 40 Gateway (HSRP Active)  | `10.1.40.1 /24`      |
|                 | Et0/2.50  | Accounting VLAN 50 Gateway (HSRP Active) | `10.1.50.1 /24`      |
|                 | Et0/2.60  | Management VLAN 60 Gateway (HSRP Active) | `10.1.60.1 /24`      |
|                 | Et0/3     | Link to `SW-WAREHOUSE` (`Et0/1`)         | `172.16.1.25 /30`    |
| SW-FLOOR-1      | VLAN 20   | Management SVI                           | `10.1.20.11 /24`     |
|                 | Et0/0     | Trunk Link to `R2` (`Et0/2`)             | `N/A`                |
|                 | Et0/1     | Trunk Link to `R1` (`Et0/3`)             | `N/A`                |
|                 | Et0/2-3   | Port-channel 1 Member Links              | `N/A`                |
|                 | Et1/0-1   | Port-channel 2 Member Links              | `N/A`                |
|                 | Po1       | LACP Trunk Link to `SW-FLOOR-2`          | `N/A`                |
|                 | Po2       | LACP Trunk Link to `SW-FLOOR-3`          | `N/A`                |
|                 | Et1/2     | Access Port (`NetAdmin-PC`, VLAN 20)     | `N/A`                |
|                 | Et1/3     | Access Port (`Sales-PC`, VLAN 30)        | `N/A`                |
| SW-FLOOR-2      | VLAN 20   | Management SVI                           | `10.1.20.12 /24`     |
|                 | Et0/0-1   | Port-channel 1 Member Links              | `N/A`                |
|                 | Et0/2-3   | Port-channel 3 Member Links              | `N/A`                |
|                 | Po1       | LACP Trunk Link to `SW-FLOOR-1`          | `N/A`                |
|                 | Po3       | LACP Trunk Link to `SW-FLOOR-3`          | `N/A`                |
|                 | Et1/0     | Access Port (`Marketing-PC`, VLAN 40)    | `N/A`                |
|                 | Et1/1     | Access Port (`Accounting-PC`, VLAN 50)   | `N/A`                |
| SW-FLOOR-3      | VLAN 20   | Management SVI                           | `10.1.20.13 /24`     |
|                 | Et0/0-1   | Port-channel 2 Member Links              | `N/A`                |
|                 | Et0/2-3   | Port-channel 3 Member Links              | `N/A`                |
|                 | Po2       | LACP Trunk Link to `SW-FLOOR-1`          | `N/A`                |
|                 | Po3       | LACP Trunk Link to `SW-FLOOR-2`          | `N/A`                |
|                 | Et1/0     | Access Port (`Management-PC`, VLAN 60)   | `N/A`                |
| SW-EDGE         | VLAN 10   | Server VLAN 10 Gateway                   | `10.1.10.1 /24`      |
|                 | Et0/0     | Link to `EDGE` (`Et0/3`)                 | `172.16.1.13 /30`    |
|                 | Et0/1     | Access Port (`HQ-Server`, VLAN 10)       | `N/A`                |
| HQ-Server       | eth0      | Centralized DNS, Web & Syslog Server     | `10.1.10.2 /24`      |
| SW-WAREHOUSE    | VLAN 70   | Shipping VLAN 70 Gateway                 | `10.1.70.1 /24`      |
|                 | VLAN 80   | Receiving VLAN 80 Gateway                | `10.1.80.1 /24`      |
|                 | Et0/0     | Link to `R1` (`Et0/2`)                   | `172.16.1.22 /30`    |
|                 | Et0/1     | Link to `R2` (`Et0/3`)                   | `172.16.1.26 /30`    |
|                 | Et0/2     | Access Port (`Shipping-PC`, VLAN 70)     | `N/A`                |
|                 | Et0/3     | Access Port (`Receiving-PC`, VLAN 80)    | `N/A`                |
| OPENWRT-REMOTE  | eth0      | LAN Bridge (`br-lan`) to `SW-REMOTE` (`Et0/0`) | `172.16.2.1 /30` |
|                 | eth1      | WAN Interface to `SW-CLOUD` (`Et1/0`)    | `192.168.206.20 /24` |
|                 | eth2      | Internet Interface (`wan_inet`) to `SW-INET` | `DHCP`           |
| SW-REMOTE       | VLAN 20   | NetAdmin VLAN 20 Gateway                 | `10.2.20.1 /24`      |
|                 | VLAN 30   | Sales VLAN 30 Gateway                    | `10.2.30.1 /24`      |
|                 | VLAN 70   | Shipping VLAN 70 Gateway                 | `10.2.70.1 /24`      |
|                 | Et0/0     | Link to `OPENWRT-REMOTE` (`eth0`)        | `172.16.2.2 /30`     |
|                 | Et0/1     | Access Port (`NetAdmin-RM-PC`, VLAN 20)  | `N/A`                |
|                 | Et0/2     | Access Port (`Sales-RM-PC`, VLAN 30)     | `N/A`                |
|                 | Et0/3     | Access Port (`Ship-RM-PC`, VLAN 70)      | `N/A`                |
| HSRP Group 1    | VIP       | VLAN 20 Virtual Gateway                  | `10.1.20.3 /24`      |
|                 | VIP       | VLAN 30 Virtual Gateway                  | `10.1.30.3 /24`      |
|                 | VIP       | VLAN 40 Virtual Gateway                  | `10.1.40.3 /24`      |
|                 | VIP       | VLAN 50 Virtual Gateway                  | `10.1.50.3 /24`      |
|                 | VIP       | VLAN 60 Virtual Gateway                  | `10.1.60.3 /24`      |

## 3. Implementation

This section details the implementation across each functional zone of the enterprise topology, moving from the perimeter gateway and core routing fabric to access switching, centralized Linux services, and remote branch connectivity.

### 3.1 Edge Site and Perimeter Security

#### Overview

The **Edge Site** acts as the boundary between the Main Site internal fabric, the Site-to-Site IPsec WAN link, and external internet access. It consists of `OPENWRT-MAIN` (perimeter firewall and VPN gateway) and `EDGE` (core aggregation router and centralized DHCP/NTP server).

#### OPENWRT-MAIN

- **Role:** Primary security perimeter for the Main Site, terminating the IKEv2 Site-to-Site IPsec VPN tunnel to the Remote Site and performing outbound NAT/PAT for internet traffic.
- **Key Features:**
  - **Policy-Based IKEv2 VPN (`swanctl`):** Establishes connection `hq-to-branch` (`start_action = start`, `unique = replace`) with `192.168.206.20` using a locally provisioned Pre-Shared Key (PSK), explicit AES-256/SHA-256/ECP-384 or MODP-2048 proposals, and Dead Peer Detection (`dpd_delay = 30s`, `dpd_action = restart`). The committed config contains no PSK. It protects traffic selectors `10.1.0.0/16, 172.16.1.0/24` $\leftrightarrow$ `10.2.0.0/16, 172.16.2.0/24`.
  - **Stateful Firewall (`fw4` / `nftables`):** The `wan` zone rejects unsolicited input and drops forwarding by default. The `lan` zone also rejects local input except explicitly allowed services; the config permits SSH from NetAdmin subnets and ICMP echo for the documented reachability checks.
  - **NAT Exemption & Outbound Masquerading:** Outbound internet traffic on `eth2` (`wan_inet`) is masqueraded, while explicit NAT exemption rules (`Exempt-NAT-Branch-LAN` and `Exempt-NAT-Branch-Transit`) bypass masquerading for destination prefixes `10.2.0.0/16` and `172.16.2.0/24` so packets match the IPsec security policy unmodified.
  - **Static Return Routing:** Static routes point `10.1.0.0/16` and `172.16.1.0/24` to `EDGE` (`172.16.1.2`).
- **Connectivity:**
  - `eth0` (`br-lan`): Connected to `EDGE` (`Ethernet0/2`).
  - `eth1` (`wan`): Connected to `SW-CLOUD` (`Ethernet0/1`) for IPsec WAN transit.
  - `eth2` (`wan_inet`): Connected to `SW-INET` (`Ethernet1`) for external internet access.

#### EDGE Router

- **Role:** Core aggregation router connecting `OPENWRT-MAIN`, `R1`, `R2`, and `SW-EDGE`, while hosting centralized DHCP pools and NTP master services.
- **Key Features:**
  - **OSPF Routing (`ospf 271`, Router ID `1.1.1.1`):** Advertises all transit links, `Loopback0` (`10.1.255.1/32`), and injects a default route (`default-information originate`) pointing to `OPENWRT-MAIN` (`172.16.1.1`). Passive-interface is enabled by default and disabled only on active OSPF neighbor links (`Et0/0`, `Et0/1`, `Et0/3`).
  - **Centralized DHCP Server:** Manages 10 DHCP pools across both Main Site (`NETADMIN-VLAN-20` through `RECEIVING-VLAN-80`) and Remote Site (`NETADMIN-REMOTE`, `SALES-REMOTE`, `SHIPPING-REMOTE`), distributing `dns-server 10.1.10.2` (`HQ-Server`) and `domain-name corp.local`.
  - **NTP Master:** Configured as `ntp master 2` on `Loopback0` (`10.1.255.1`) to provide consistent timestamps across network infrastructure.
- **Connectivity:**
  - `Ethernet0/0` to `R1`, `Ethernet0/1` to `R2`, `Ethernet0/2` to `OPENWRT-MAIN`, and `Ethernet0/3` to `SW-EDGE`.

### 3.2 Main Site

#### Overview

The **Main Site** supports departmental user access across three floors (`SW-FLOOR-1`, `SW-FLOOR-2`, `SW-FLOOR-3`) backed by dual Layer 3 distribution routers (`R1` and `R2`) running OSPF and HSRPv2.

#### SW-FLOOR-1, SW-FLOOR-2, SW-FLOOR-3 (Layer 2 Access & Distribution Switches)

- **Role:** Provide departmental VLAN access, redundant LACP inter-switch trunks, and deterministic Spanning Tree forwarding.
- **Key Features:**
  - **LACP EtherChannels:** Full-mesh Layer 2 trunking between floor switches using LACP (`channel-group ... mode active`):
    - `Port-channel 1`: `SW-FLOOR-1` (`Et0/2-3`) $\leftrightarrow$ `SW-FLOOR-2` (`Et0/0-1`)
    - `Port-channel 2`: `SW-FLOOR-1` (`Et1/0-1`) $\leftrightarrow$ `SW-FLOOR-3` (`Et0/0-1`)
    - `Port-channel 3`: `SW-FLOOR-2` (`Et0/2-3`) $\leftrightarrow$ `SW-FLOOR-3` (`Et0/2-3`)
  - **VTP Transparent Mode:** All switches run `vtp mode transparent` with local VLAN definitions (`20`, `30`, `40`, `50`, `60`, and `99`).
  - **Rapid PVST+ Root Bridge Priorities:**
    - `SW-FLOOR-1`: Configured priority `24576` for VLANs `20, 30, 40, 50, 60` (preferred root).
    - `SW-FLOOR-2`: Configured priority `28672` for VLANs `20, 30, 40, 50, 60` (backup root).
    - `SW-FLOOR-3`: No explicit per-VLAN priority; it uses the platform default and is not configured as a primary or secondary root.
  - **Out-of-Band Management SVI:** Each switch hosts a management interface in VLAN 20 (`10.1.20.11`–`.13`) with default gateway `10.1.20.3`.
- **Connectivity:**
  - End-user hosts connect to access ports (`NetAdmin-PC` on `SW-FLOOR-1 Et1/2`, `Sales-PC` on `SW-FLOOR-1 Et1/3`, `Marketing-PC` on `SW-FLOOR-2 Et1/0`, `Accounting-PC` on `SW-FLOOR-2 Et1/1`, `Management-PC` on `SW-FLOOR-3 Et1/0`).
  - `SW-FLOOR-1` connects via 802.1Q trunks (`Et0/0` and `Et0/1`) to `R2` and `R1`.

#### R1 and R2 (Layer 3 Distribution & HSRP Gateways)

- **Role:** Provide redundant inter-VLAN routing for VLANs `20`–`60` and dual-homed transit to `EDGE` and `SW-WAREHOUSE`.
- **Key Features:**
  - **HSRPv2 First-Hop Redundancy (`standby 1`):** Configured across subinterfaces `.20`–`.60` with virtual IPs `10.1.20.3`–`10.1.60.3`. Public templates omit HSRP authentication; provision matching authentication locally on both peers if required.
  - **Active/Standby Election & Uplink Tracking:** `R2` is configured as the active gateway (`priority 150`, `preempt`) and monitors its upstream link to `EDGE` via Enhanced Object Tracking (`track 1 interface Ethernet0/0 line-protocol`, `decrement 60`), automatically lowering priority to `90` so `R1` (`priority 100`) assumes active forwarding upon uplink loss.
  - **Symmetric OSPF Cost Engineering:** `R2` subinterfaces use `ip ospf cost 10` (preferred return path for active HSRP VLANs `20`–`60`), while `R1` uses `ip ospf cost 10` on `Ethernet0/2` toward `SW-WAREHOUSE` (preferred path for Warehouse VLANs `70`–`80`).
  - **DHCP Relay:** All subinterfaces forward client DHCP broadcasts to `EDGE` (`ip helper-address 10.1.255.1`).

### 3.3 Server Room and Centralized Services

#### SW-EDGE (Layer 3 Switch)

- **Role:** Provides Layer 3 gateway (`Vlan10`, `10.1.10.1/24`) and OSPF routing (`Router ID 6.6.6.6`) for the Server Room segment.
- **Connectivity:** Connects upstream to `EDGE` (`172.16.1.13/30`) and downstream to `HQ-Server` via access port `Ethernet0/1` (`VLAN 10`).

#### HQ-Server (Alpine Linux Docker Container)

- **Role:** Hosts centralized internal DNS, Web, and Syslog services at `10.1.10.2/24` for both headquarters and remote branch sites.
- **Key Features:**
  - **Internal DNS (`dnsmasq`):** Authoritative for the `corp.local` domain (`hq-server.corp.local`, `web.corp.local`, `dns.corp.local`, `syslog.corp.local`, `edge.corp.local`, `openwrt-main.corp.local`, `openwrt-remote.corp.local`) and forwards external queries to `8.8.8.8` and `1.1.1.1`.
  - **Internal Web Portal (`nginx`):** Serves internal web content on TCP port `80` (`http://web.corp.local`).
  - **Centralized Syslog (`rsyslog`):** Listens on UDP port `514` (`imudp`) and writes per-host logs dynamically to `/var/log/cisco/%HOSTNAME%.log`.
  - **Container Persistence:** Copy the tracked `configs/HQ-SERVER/www/index.html` to `/etc/network/services/www/index.html` along with the other service configs; `post-up` hooks in `/etc/network/interfaces` initialize the services on container boot.

### 3.4 Warehouse

#### SW-WAREHOUSE (Layer 3 Switch)

- **Role:** Serves as the Layer 2/Layer 3 gateway for Warehouse operations (`VLAN 70` Shipping `10.1.70.1/24` and `VLAN 80` Receiving `10.1.80.1/24`).
- **Key Features:**
  - **Redundant OSPF Uplinks (`Router ID 4.4.4.4`):** Dual routed uplinks to `R1` (`172.16.1.22/30`, primary `ip ospf cost 10`) and `R2` (`172.16.1.26/30`, backup `ip ospf cost 20`).
  - **Centralized Services Integration:** Relays DHCP requests for VLANs `70` and `80` to `10.1.255.1`, synchronizes time with `ntp server 10.1.255.1`, and streams Syslog messages to `10.1.10.2`.
- **Connectivity:** Connects `Shipping-PC` (`Ethernet0/2`, VLAN 70) and `Receiving-PC` (`Ethernet0/3`, VLAN 80).

### 3.5 Remote Site

#### SW-REMOTE (Layer 3 Switch)

- **Role:** Provides local inter-VLAN routing and access switching for branch users across `VLAN 20` (`10.2.20.1/24`), `VLAN 30` (`10.2.30.1/24`), and `VLAN 70` (`10.2.70.1/24`).
- **Key Features:**
  - **Cross-VPN DHCP Relay:** Configured with `ip helper-address 10.1.255.1` on `Vlan20`, `Vlan30`, and `Vlan70`, allowing branch clients to obtain dynamic IP leases, DNS (`10.1.10.2`), and domain settings (`corp.local`) directly from `EDGE` across the IPsec tunnel.
  - **Default Routing:** Routes all non-local traffic via `ip route 0.0.0.0 0.0.0.0 172.16.2.1` to `OPENWRT-REMOTE`.
- **Connectivity:** Connects `NetAdmin-RM-PC` (`Et0/1`), `Sales-RM-PC` (`Et0/2`), and `Ship-RM-PC` (`Et0/3`).

#### OPENWRT-REMOTE

- **Role:** Secures the Remote Site perimeter, maintains the Site-to-Site IKEv2 VPN tunnel to `OPENWRT-MAIN`, and provides local internet breakout via NAT/PAT.
- **Key Features:**
  - **Responder IPsec Tunnel (`swanctl`):** Configured with connection `branch-to-hq` (`start_action = trap`, `unique = replace`) peering with `192.168.206.10`.
  - **NAT Exemption & Stateful Firewall:** Exempts `10.1.0.0/16` and `172.16.1.0/24` from outbound masquerading (`Exempt-NAT-HQ-LAN`, `Exempt-NAT-HQ-Transit`) and permits bidirectional encrypted traffic between `lan` and `wan` zones (`Allow-VPN-Branch-to-HQ`, `Allow-VPN-HQ-to-Branch`).

### 3.6 Network Device Hardening

Security controls applied across Cisco IOS and OpenWrt devices include:

- **Switchport Hardening:**
  - All unused switch interfaces are administratively `shutdown`, configured as `switchport mode access`, `switchport nonegotiate` (DTP disabled), and assigned to `VLAN 99` (`BLACKHOLE`).
  - Active user access ports enforce `switchport port-security` (`maximum 2`, `violation restrict`, sticky MAC learning) along with `spanning-tree portfast edge default` and `bpduguard default`.
- **Management Plane Protection:**
  - SSH version 2 is enforced with AES-CTR encryption (`aes256-ctr`, `aes192-ctr`, `aes128-ctr`) and `transport input ssh` on VTY lines; Telnet and HTTP/HTTPS servers (`no ip http server`, `no ip http secure-server`) are disabled.
  - Standard ACL `VTY-NETADMIN` restricts VTY access exclusively to `10.1.20.0/24` and `10.2.20.0/24`.
  - OpenWrt firewalls (`OPENWRT-MAIN` and `OPENWRT-REMOTE`) permit TCP port `22` (SSH) solely from `10.1.20.0/24` and `10.2.20.0/24` (`Allow-SSH-NetAdmin-LAN`, `Allow-SSH-NetAdmin-VPN`) and actively reject SSH attempts from all other internal VLANs (`Block-SSH-Other-VLANs`).
  - Cisco Discovery Protocol (`no cdp run`) and DNS lookup (`no ip domain-lookup`) are disabled globally.
  - The public configs omit local Cisco admin accounts and SNMP communities. Create local admin accounts before using SSH; SNMPv2c is not enabled in these sanitized templates.
- **Inter-VLAN ACL:** `RESTRICT-USER-VLANS` is attached inbound on VLANs 30, 40, and 60 on both `R1` and `R2`. It denies IP traffic from those source VLANs to `10.1.50.0/24` and permits other IP traffic. This is a stateless IPv4 ACL and does not cover every source VLAN. The captured tests cover selected denied and permitted paths; see [results/acl-validation.txt](results/acl-validation.txt). They do not prove every possible source/destination path.

> [!NOTE]
> For lab demonstration and troubleshooting convenience, the following non-production settings are present in the device configurations:
> - Console and auxiliary lines use `privilege level 15` and `exec-timeout 0 0` without local login prompts. VTY sessions use a 10-minute idle timeout; the sanitized configs require a locally provisioned admin account.
> - `SW-FLOOR-1` serves as a single Layer 2 aggregation point connecting `SW-FLOOR-2` and `SW-FLOOR-3` to routers `R1` and `R2`; in a production deployment, `SW-FLOOR-2` and `SW-FLOOR-3` would be dual-homed directly to the distribution routers to eliminate a single point of failure.

### 3.7 WAN and External Connectivity Simulation

- **SW-CLOUD:** Layer 2 switch interconnecting `OPENWRT-MAIN` (`eth1`, `192.168.206.10/24`) and `OPENWRT-REMOTE` (`eth1`, `192.168.206.20/24`) to emulate an untrusted public WAN transport network where all inter-site traffic is encrypted via ESP/UDP-4500.
- **SW-INET:** Layer 2 switch providing external internet connectivity (`eth2` DHCP uplinks on both OpenWrt gateways) so internal hosts and `HQ-Server` can resolve external DNS queries and reach upstream repositories.

## 4. Testing and Validation

This section documents the verification procedures used to validate end-to-end connectivity, OSPF convergence, HSRP failover, and firewall/VPN security enforcement.

Files under `results/` are captured lab outputs, not regenerated artifacts. Some predate the current sanitized and hardened configuration templates. Historical output is retained as evidence of the earlier run; secret values have been redacted where necessary. Re-run the relevant scenario to claim validation of a current configuration change.

### 4.1 Internal Host and Cross-VPN Connectivity

End-host verification is executed from VPCS clients across both headquarters (`NetAdmin-PC`, `Sales-PC`, `Marketing-PC`, `Accounting-PC`, `Management-PC`, `Shipping-PC`, `Receiving-PC`) and the remote branch (`NetAdmin-RM-PC`, `Sales-RM-PC`, `Ship-RM-PC`):

| Test Command                  | Validation Purpose                                                       |
|-------------------------------|--------------------------------------------------------------------------|
| `show ip`                     | Confirm IP, subnet mask, gateway (`.3` HSRP VIP or `.1` SVI), and DNS (`10.1.10.2`) |
| `ping 10.1.10.2`              | Verify Layer 3 inter-VLAN and cross-VPN reachability to `HQ-Server`      |
| `ping web.corp.local`         | Validate authoritative DNS resolution (`10.1.10.2`) across the IPsec tunnel |
| `ping 8.8.8.8`                | Confirm outbound internet reachability via OSPF default route and OpenWrt NAT |

#### Results

Detailed host output logs are stored in:  
[results/connectivity-internal.txt](results/connectivity-internal.txt)

### 4.2 OSPF Validation

OSPF neighbor adjacency and dynamic route convergence are verified across all five participating Cisco Layer 3 devices (`EDGE`, `R1`, `R2`, `SW-EDGE`, `SW-WAREHOUSE`):

#### Commands Used

```
show ip ospf neighbor
show ip route ospf
```

#### Validation Steps

1. Capture baseline OSPF neighbor states (`FULL`) and routing tables across all five routers/L3 switches under normal operation.
2. Administratively shut down `R1` uplinks and verify that `EDGE`, `R2`, `SW-EDGE`, and `SW-WAREHOUSE` reconverge dynamically over redundant links.
3. Restore `R1`, shut down `R2` uplinks, and verify dynamic reconvergence across the remaining devices.

#### Results

- [results/ospf-baseline.txt](results/ospf-baseline.txt)
- [results/ospf-r1-down.txt](results/ospf-r1-down.txt)
- [results/ospf-r2-down.txt](results/ospf-r2-down.txt)

### 4.3 HSRP Failover Validation

First-hop gateway redundancy and upstream interface tracking are verified between `R2` (Active) and `R1` (Standby):

#### Commands Used

```
show standby brief
show standby
ping 10.1.10.2 -t
```

#### Validation Steps

1. Verify `R2` holds `Active` state (`Priority 150`, `Track object 1 state Up decrement 60`) and `R1` holds `Standby` state (`Priority 100`) for HSRP Group `1` across VLANs `20`–`60`.
2. Initiate continuous ICMP echo requests (`ping 10.1.10.2 -t`) from `NetAdmin-PC` (`10.1.20.51`, gateway `10.1.20.3`).
3. Administratively shut down `Ethernet0/0` on `R2` to trigger `track 1` (`Up -> Down`), reducing `R2` priority from `150` to `90` and causing `R1` to preemptively take over as `Active` with minimal packet loss (2–3 ICMP timeouts during failover).
4. Re-enable `Ethernet0/0` on `R2` (`no shutdown`) and verify `R2` reclaims `Active` status; the recovery transitions and final states are included in [results/hsrp-r2-down.txt](results/hsrp-r2-down.txt).

#### Results

- [results/hsrp-baseline.txt](results/hsrp-baseline.txt)
- [results/hsrp-r2-down.txt](results/hsrp-r2-down.txt)

> **Evidence caveat:** `hsrp-baseline.txt` currently shows both R1 and R2 as Active in separate outputs without timestamps establishing a common snapshot. Do not treat those two outputs as a consistent simultaneous baseline; the failover/recovery sequence is recorded in `hsrp-r2-down.txt`.

### 4.4 IPsec VPN and Firewall ACL Validation

Security policy enforcement, single-SA tunnel stability, and centralized logging are validated on the OpenWrt gateways and `HQ-Server`:

#### Commands Used

```sh
# On OPENWRT-MAIN / OPENWRT-REMOTE
swanctl --list-sas
nft list ruleset | grep -E "500|4500|esp"

# On VPCS Clients (TCP port 22 probe)
ping 172.16.1.1 -P 6 -p 22
ping 172.16.2.1 -P 6 -p 22

# On HQ-Server
nslookup web.corp.local 127.0.0.1
wget -qO- http://web.corp.local
ls -lh /var/log/cisco/
```

#### Validation Outcomes

- `swanctl --list-sas` confirms a single established IKEv2 SA (`ESTABLISHED`) and installed ESP child SA (`INSTALLED, TUNNEL`) with bidirectional packet counters incrementing.
- TCP/22 probes from `NetAdmin-PC` (`10.1.20.51`) reach both gateways; VPCS reports a timeout when closing its probe, so this evidence does not establish a successful SSH login. Probes from `Sales-PC` (`10.1.30.11`) receive `RST returned`.
- `RESTRICT-USER-VLANS` denies the tested Sales-PC and Marketing-PC pings to Accounting and permits the tested NetAdmin-to-Accounting and Sales-PC-to-server/Marketing paths. The R2 deny counter increases by eight matches; see [results/acl-validation.txt](results/acl-validation.txt). TCP/22 results show reachability or rejection only, not successful SSH authentication.
- `HQ-Server` resolves internal `corp.local` records via `dnsmasq`, serves HTTP via `nginx`, and receives Syslog from both OpenWrt gateways and R1/R2/EDGE; see [results/syslog-validation.txt](results/syslog-validation.txt). That capture includes manual runtime changes: `logging trap notifications` on R1/R2/EDGE, while tracked Cisco configs still specify `logging trap warnings`. It also captures `/var/log/cisco/` as mode `777`, whereas the tracked HQ-Server startup config sets mode `750`. Therefore, the capture proves log delivery after the documented runtime steps, not that the checked-in configuration produces the same trap level or directory permissions.

#### Results

- [results/vpn-firewall-validation.txt](results/vpn-firewall-validation.txt)
- [results/acl-validation.txt](results/acl-validation.txt)
- [results/syslog-validation.txt](results/syslog-validation.txt)

## Appendices

### A. Device Configuration Files

- [configs/EDGE.cfg](configs/EDGE.cfg)
- [configs/R1.cfg](configs/R1.cfg)
- [configs/R2.cfg](configs/R2.cfg)
- [configs/SW-FLOOR-1.cfg](configs/SW-FLOOR-1.cfg)
- [configs/SW-FLOOR-2.cfg](configs/SW-FLOOR-2.cfg)
- [configs/SW-FLOOR-3.cfg](configs/SW-FLOOR-3.cfg)
- [configs/SW-EDGE.cfg](configs/SW-EDGE.cfg)
- [configs/SW-WAREHOUSE.cfg](configs/SW-WAREHOUSE.cfg)
- [configs/SW-REMOTE.cfg](configs/SW-REMOTE.cfg)
- [configs/OPENWRT-MAIN/](configs/OPENWRT-MAIN/)
- [configs/OPENWRT-REMOTE/](configs/OPENWRT-REMOTE/)
- [configs/HQ-Server/](configs/HQ-SERVER/)

### B. References

- [Cisco Networking Academy](https://www.netacad.com)
- [Cisco IOS Master Command List](https://www.cisco.com/c/en/us/td/docs/ios-xml/ios/mcl/allreleasemcl/all-book.html)
- [Cisco IOS Command References](https://www.cisco.com/c/en/us/support/ios-nx-os-software/ios-15-5m-t/products-command-reference-list.html)
- [strongSwan `swanctl` Documentation](https://docs.strongswan.org/docs/latest/swanctl/swanctlConf.html)
- [OpenWrt `fw4` / Firewall Configuration Guide](https://openwrt.org/docs/guide-user/firewall/firewall_configuration)
- [GNS3 Official Documentation](https://docs.gns3.com)
- [Alpine Linux Wiki](https://wiki.alpinelinux.org/wiki/Main_Page)

### C. License

This project is licensed under the [GNU General Public License v3.0](LICENSE).
