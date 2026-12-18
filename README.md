# XCH2 Server

[Русский](README.ru.md)

Your own VPN server that looks like an ordinary website. One command installs it and shows a
QR code for the **XCH2 Client** app.

- Works over HTTPS on port 443. Without a key, a visitor sees only a web page.
- Gets and renews its certificate by itself. No nginx, certbot or port 80.
- One program, no database, no control panel open to the internet.
- For yourself or for sale: every link has its own key and, if you want, a time limit.
- Does not record client addresses or the sites they open.
- Connects only with the XCH2 Client app for iPhone and iPad.

## Install

There is one script for everyone. Choose your guide:

- **[I have no server yet](docs/NO_SERVER.md)** — from choosing a VPS to connecting, no experience
  needed, about 15 minutes.
- **[I already have a server](docs/HAVE_SERVER.md)** — including one that runs a website.

In short, if you know what you are doing:

```sh
curl -fsSL https://raw.githubusercontent.com/ticketsnotificationstoyou/xch2-server/main/install.sh -o install.sh
sudo bash install.sh
```

You need Ubuntu 22.04+ or Debian 12+, a public IPv4 address, KVM virtualization and a domain that
points to the server (a free one will do). The certificate comes from [Let's Encrypt](https://letsencrypt.org/repository/): by installing you accept its terms.

## Links

One link works on up to 3 devices at once, for example a phone, a tablet and a laptop. If one more
device connects, the one silent the longest is disconnected. Each link has its own key, so turning one
off does not affect the others.

```sh
sudo xch2 add laptop                  # new link and its QR code
sudo xch2 link laptop                 # show them again
sudo xch2 link laptop --png qr.png    # save the QR code as a picture
sudo xch2 list                        # term, devices online, last use, traffic this month
sudo xch2 remove laptop               # the link stops working at once
sudo xch2 status
```

An ordinary link has no time limit. A link for a customer can have one, and you can extend it later;
the link itself stays the same:

```sh
sudo xch2 add ivan --days 30          # 30 days from this minute
sudo xch2 add petr --until 2027-03-31 # up to and including March 31
sudo xch2 extend ivan --days 30       # 30 more days on top of the remaining ones
sudo xch2 extend ivan --forever       # remove the limit
```

The number of devices can be changed too:

```sh
sudo xch2 add family --devices 6      # up to 6 devices at once (from 1 to 20)
sudo xch2 devices ivan 1              # only one device; the link stays the same
```

More: **[How to sell links](docs/SELL_LINKS.md)**.

## Update and remove

To update, run the two installation commands again. Settings and links stay the same.
To remove the server with all its keys:

```sh
sudo bash install.sh --uninstall
```

## If it does not work

| What you see | What to do |
|---|---|
| The domain points to another address | Fix the A record and wait a few minutes |
| No valid certificate | Open TCP port 443 in the hosting panel, turn off the Cloudflare proxy, run the installer again in a few minutes |
| Port 443 is already used | The installer offers another port, see [the guide](docs/HAVE_SERVER.md) |
| The app says the key is not accepted | The link was removed. Create a new one: `sudo xch2 add NAME` |
| The app says the link has expired | Extend it: `sudo xch2 extend NAME --days 30` |

Details are in the server journal: `sudo journalctl -u xch2 -n 50`

## Settings

The file is `/etc/xch2/xch2.env`. After a change: `sudo systemctl restart xch2`.

| Setting | Meaning |
|---|---|
| `XCH_NAME` | Server name in new links |
| `XCH_DNS` | DNS server for devices, `8.8.8.8` by default |
| `XCH_SUBNET` | Network inside the tunnel, a private /16 |
| `XCH_MTU` | 1380 by default; after a change, create the links again |
| `XCH_CLIENT_TO_CLIENT` | `yes` lets devices see each other |
| `XCH_CERT`, `XCH_CERT_KEY` | Your own certificate files instead of Let's Encrypt |
| `XCH_LISTEN` | Port, for example `:8443`. Anything but 443 needs your own certificate |

The page for visitors is in `/var/lib/xch2/www`. Replace it with your own site: the less your
server looks like the others, the better. Back up `/etc/xch2` to keep the links when you move
to another server.

## Good to know

- The VPN hides your traffic from the local network and provider. The hosting company still sees
  the server's address and traffic volume.
- For every link the server keeps the date of the last connection and the traffic of the month. This
  data has no addresses or sites.
- A server address can be blocked by a provider or country. Then a server with another address helps.
- IPv6 sites open over IPv4.

## Terms of use

XCH2 Server is free to install and use, also to sell access to your server. It works only with the
XCH2 Client app. The program is distributed without source code. Full terms: [TERMS.md](TERMS.md).
