var data = require("./records.json");
var secrets = require("./secrets.json");
var REG_NONE = NewRegistrar("none");
var DSP_CLOUDFLARE = NewDnsProvider("cloudflare");

function proxy(r) {
  return r.proxied ? CF_PROXY_ON : CF_PROXY_OFF;
}

function target(r) {
  if (r.secret === undefined) return r.target;
  if (secrets[r.secret] === undefined) throw "missing secret address " + r.secret;
  return secrets[r.secret];
}

function build(r) {
  switch (r.type) {
    case "A":
      return A(r.name, target(r), proxy(r));
    case "AAAA":
      return AAAA(r.name, r.target, proxy(r));
    case "CNAME":
      return CNAME(r.name, r.target, proxy(r));
    case "MX":
      return MX(r.name, r.priority, r.target);
    case "TXT":
      return TXT(r.name, r.target);
    case "CAA":
      return CAA(r.name, r.tag, r.target);
  }
  throw "unsupported record type " + r.type;
}

data.zones.forEach(function (zone) {
  D(
    zone,
    REG_NONE,
    DnsProvider(DSP_CLOUDFLARE),
    DefaultTTL(1),
    IGNORE("", "AAAA", "100::"),
    IGNORE("", "HTTPS"),
    IGNORE("_acme-challenge", "TXT"),
    IGNORE("_acme-challenge.**", "TXT"),
    data.records
      .filter(function (r) {
        return r.zone === zone;
      })
      .map(build)
  );
});
