# I already have a server

[Русский](HAVE_SERVER.ru.md) · [I have no server yet](NO_SERVER.md)

You need Ubuntu 22.04+ or Debian 12+, root access, a public IPv4 address and KVM virtualization. The
installer adds one program and one service and does not change the settings of your websites.

First, see whether port 443 is free:

```sh
sudo ss -ltnp 'sport = :443'
```

## Port 443 is free

The list is empty — install as usual:

```sh
curl -fsSL https://raw.githubusercontent.com/ticketsnotificationstoyou/xch2-server/main/install.sh -o install.sh
sudo bash install.sh
```

Type a domain that points to this server. If you have none, take a [free one](NO_SERVER.md#2-point-a-domain-to-the-server).

## Port 443 is used by a website

The commands are the same. XCH2 works next to the website on another port, **8443** by default, and
uses its certificate. The website itself is not touched.

- Type the domain of the website. A **certbot** certificate is found by itself, and so is the renewed one.
- For a certificate from another program, give the files:

```sh
sudo bash install.sh --domain example.com --port 8443 \
  --cert /path/fullchain.pem --cert-key /path/privkey.pem
```

- If your hosting panel has a firewall, open the chosen TCP port there.

**What is worse about it:** an unusual port is more noticeable and gets blocked more often. Where VPNs
are blocked, a separate server with port 443 is better.

## What changes on the server

| What | Where |
|---|---|
| Program | `/usr/local/bin/xch2` |
| Service | `xch2.service` |
| Settings and keys | `/etc/xch2` |
| Certificate and the page for visitors | `/var/lib/xch2` |
| Packet forwarding and BBR | `/etc/sysctl.d/90-xch2.conf` |
| iptables rules marked `xch2` | in effect while the service runs |

- The tunnel network is chosen so that it does not overlap existing ones, for example of another VPN.
- With **UFW** no extra rules are needed: the service opens its port by itself.
- Docker and another VPN usually do not interfere.

To remove all of this: `sudo bash install.sh --uninstall`

## Install without questions

```sh
sudo bash install.sh --yes --domain vpn.example.com --name "Home"
```

The first link is called `phone`. For a script, `sudo xch2 link phone | cat` prints its link.

For links and settings, see the [main guide](../README.md#links).
