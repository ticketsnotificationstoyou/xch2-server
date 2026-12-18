# I have no server yet

[Русский](NO_SERVER.ru.md) · [I already have a server](HAVE_SERVER.md)

You will rent a small server (VPS), run one command and scan a QR code with your phone. No experience
is needed; it takes about 15 minutes.

## 1. Rent a server

Any hosting company and its cheapest plan will do. When ordering, choose:

| Setting | Value |
|---|---|
| System | **Ubuntu 24.04** (or 22.04, Debian 12) |
| Memory | 512 MB or more |
| Type | VPS or VDS with **KVM** virtualization |
| Address | a public **IPv4** — sometimes it is a separate option |
| Traffic | 1 TB a month or more, or unlimited |
| Country | the one you want to appear online from |

The closer the country, the faster the connection. Websites will see the server's country and address.

After payment you get the server's **IP address**, for example `203.0.113.10`, and the **password** of
the user `root`.

## 2. Point a domain to the server

A domain is required: the server gets its certificate for it and looks like an ordinary website.

**If you have no domain**, take a free one:

1. Open [duckdns.org](https://www.duckdns.org) and sign in, for example with Google.
2. Think of a name, type it into the **sub domain** field and press **add domain**.
3. In the row with the new name, type your server's address into **current ip** and press **update ip**.

Your domain is `name.duckdns.org`.

**If you have a domain**, create a record in its DNS settings:

| Type | Name | Value |
|---|---|---|
| A | `vpn` | IP address of your server |

This gives you an address like `vpn.example.com`. In Cloudflare, turn the proxy off for this record: the
cloud must be gray.

## 3. Connect to the server

Open **Terminal** (Mac) or **PowerShell** (Windows 10 or newer) and type, with your own address:

```sh
ssh root@203.0.113.10
```

Answer `yes` to `Are you sure you want to continue connecting?`. Then type the password: the letters
are not shown, this is normal. The server may ask you to choose a new password right away.

## 4. Run the installer

Copy both lines, paste them into the same window and press Enter:

```sh
curl -fsSL https://raw.githubusercontent.com/ticketsnotificationstoyou/xch2-server/main/install.sh -o install.sh
bash install.sh
```

The installer asks for:

- **language** — press Enter for English;
- **domain** — the one you prepared in step 2.

In a minute you will see a QR code.

## 5. Connect your phone

1. Install the **XCH2 Client** app.
2. Tap “Add server” → “Scan QR code” and point the camera at the screen.
3. Tap the circle and allow the app to add a VPN.

Done. The QR code is the key to your server: do not show it to anyone or send screenshots of it.

## More devices

The same link works on up to 3 devices at once: open it on a tablet or another phone too. For a
separate person, make a separate link. Connect to the server again (step 3) and run:

```sh
xch2 add anna
```

Want to give other people access for a time? See [How to sell links](SELL_LINKS.md).

## It does not work

- **The domain points to another address.** Check the IP address in step 2 and wait a few minutes.
- **No certificate.** In the hosting panel, find “Firewall” or “Security group” and allow incoming
  **TCP 443**. In a few minutes run `bash install.sh` again.
- **No `/dev/net/tun`.** This plan does not allow VPN. You need one with KVM.
- **`ssh` does not connect.** Check the address and wait: a new server takes a few minutes to start.

For everything else, see the [main guide](../README.md#if-it-does-not-work).
