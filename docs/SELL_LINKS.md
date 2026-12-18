# How to sell links

[Русский](SELL_LINKS.ru.md) · [Main guide](../README.md)

One server can serve both you and your customers. You create a separate link with a time limit for each
customer. All the customer needs is the link and the **XCH2 Client** app.

| For whom | Command | Term |
|---|---|---|
| Yourself and family | `xch2 add phone` | none |
| A customer | `xch2 add ivan --days 30` | 30 days |

Run the commands as `root` or put `sudo` in front of them.

## A new customer

```sh
xch2 add ivan --days 30
xch2 link ivan --png ivan.png
```

The first command shows the link; copy it and send it to the customer. The second saves the QR code as a
picture. The term starts at once, so create the link after the payment.

**One link works on up to 3 devices at once.** If more connect, the extra ones keep disconnecting each
other, so the link cannot be shared widely. You can set the number of devices when you sell:

```sh
xch2 add ivan --days 30 --devices 1   # a plan for one device
xch2 add family --days 30 --devices 6 # a family plan
xch2 devices ivan 3                   # change it later, the link stays the same
```

## Extending

```sh
xch2 extend ivan --days 30
```

The days are added to the remaining ones or, if the term is already over, to today. The link stays the same
and the customer does not have to change anything.

## Who uses it and whose term is ending

```sh
xch2 list
```

```
LINK    TERM                                  DEVICES NOW   LAST SEEN          THIS MONTH
petr    EXPIRED 2027-01-10 14:20              0 of 3        2027-01-10 14:19   8.4 GB
ivan    until 2027-01-31 09:05, 12 days left  2 of 3        online             21.7 GB
phone   no time limit                         0 of 3        2027-01-18 22:40   3.1 GB
```

Links that have ended or will end first are at the top. Only you see these names: the server name shown to
customers is the same for everyone.

## When the term is over

The server disconnects the customer within 20 seconds, and the app explains why. The link stays in the
list: you can extend or remove it.

```sh
xch2 remove petr
```

This is also how you close access early, for example after a refund.

## Think about this beforehand

- **Traffic.** Add up what all customers use and compare it with your plan: 50 customers with 40 GB each
  make 2 TB a month.
- **Hosting rules.** Some hosting companies do not allow a VPN for other people. Complaints about what your
  customers do will come to you as the owner of the server.
- **Law.** You are the seller. In some countries VPN services need a permit or are banned. Find out the
  rules of your country and of the countries your customers live in.
- **Blocking.** If the server's address gets blocked, copy `/etc/xch2` to a new server, point the A
  record to it and run the installer there. Your customers' links will keep working.
- **Backup.** Keep a copy of `/etc/xch2` in a safe place: it has all the keys and terms.
- Payments are not a part of the server: you check the payment yourself and then run the command.
