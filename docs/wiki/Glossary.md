# Glossary

Every term the labs use, defined once.

- **A record** — a name → an IPv4 address.
  `www.corp.lab → 172.30.0.80`.
- **AAAA record** — a name → an IPv6 address.
- **Authoritative server** — a name server that owns a
  zone and answers for it from its own zone files.
  `ns1` and `ns2` are authoritative for the lab zones.
- **Cache** — stored answers a resolver reuses until
  their TTL runs out. The resolver's cache is why the
  second query takes 0 msec.
- **CNAME record** — a name → another name. `blog`
  is not a server; it is another name for `www`.
- **Delegation** — the pointer from a parent zone to a
  child's name servers. The root delegates `com.` to
  the TLD servers; `com.` delegates `example.com.` to
  its servers.
- **DNSSEC** — signatures on DNS answers, so a resolver
  can prove an answer was not tampered with. The lab
  zones are unsigned, which is why the resolver marks
  them `domain-insecure`.
- **Forwarding** — a resolver sending queries for a
  zone to a specific server instead of walking the
  hierarchy. The lab resolver forwards `.lab` to `ns1`.
- **Glue record** — the IP address of a name server,
  served in the additional section so a resolver does
  not have to look it up separately.
- **MX record** — where mail for a zone goes, with a
  preference number. Lower preference is tried first.
- **Negative caching** — caching the fact that a name
  does NOT exist (NXDOMAIN), for the SOA `minimum`
  timer.
- **NOTIFY** — the message a primary sends its
  secondaries when a zone changes, so they transfer
  promptly instead of waiting for the refresh timer.
- **NS record** — which servers are authoritative for a
  zone.
- **NXDOMAIN** — the status code for "this name does
  not exist."
- **PTR record** — an IP → a name (reverse DNS).
  `dig -x 172.30.0.80` asks for one.
- **Recursive resolver** — a server that does the whole
  lookup for you and returns one answer. The lab
  resolver is one.
- **REFUSED** — the status code for "I will not answer
  that." An authoritative-only server returns it for
  names outside its zones.
- **resolv.conf** — the file that tells a machine which
  resolver to ask (`nameserver`) and which suffixes to
  try (`search`).
- **Secondary (slave)** — a name server that holds
  copies of zones transferred from a primary. `ns2` is
  one. It never edits a zone itself.
- **Serial** — the version number in a zone's SOA
  record. A secondary only transfers when the serial
  goes up.
- **SERVFAIL** — the status code for "I tried, and
  something is wrong on my side."
- **SOA record** — the start of authority for a zone:
  the primary server, the admin contact, the serial,
  and the refresh / retry / expire / minimum timers.
- **Split horizon** — serving different answers to
  different networks from the same server, with BIND
  views.
- **TTL (time to live)** — how many seconds a cached
  answer is good for. Set per record, in seconds.
- **TXT record** — free-form text. SPF, DKIM and
  verification tokens all live in TXT records.
- **View** — a BIND configuration for one class of
  clients, with its own zones. The first matching view
  wins.
- **Zone** — the part of the namespace one server is
  authoritative for, described by a zone file.
- **Zone file** — the text file describing a zone: SOA,
  NS, and the records. `db.corp.lab` is one.
- **Zone transfer (AXFR)** — a secondary copying a
  whole zone from its primary.

Next: [Troubleshooting](Troubleshooting)
