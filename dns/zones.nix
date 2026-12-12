let
  addr = {
    jupiter.secret = "jupiter";
    astral.secret = "astral";
    noctuae.secret = "noctuae";
  };
in
{
  addresses = addr;

  zones = [
    "shatteredsky.net"
    "quilling.dev"
  ];

  workers = [
    "shatteredsky.net"
    "quilling.dev"
    "timothy.quilling.dev"
    "timothy.e.quilling.dev"
  ];

  names = {
    "glaux.shatteredsky.net".address = addr.noctuae;
    "noctuae.shatteredsky.net".address = addr.noctuae;
    "astral.shatteredsky.net".address = addr.astral;
    "headscale.shatteredsky.net".address = addr.astral;
  };

  records = [
    {
      name = "shatteredsky.net";
      type = "MX";
      priority = 10;
      target = "aspmx.l.google.com.";
    }
    {
      name = "shatteredsky.net";
      type = "MX";
      priority = 20;
      target = "alt1.aspmx.l.google.com.";
    }
    {
      name = "shatteredsky.net";
      type = "MX";
      priority = 30;
      target = "alt2.aspmx.l.google.com.";
    }
    {
      name = "shatteredsky.net";
      type = "MX";
      priority = 40;
      target = "aspmx2.googlemail.com.";
    }
    {
      name = "shatteredsky.net";
      type = "MX";
      priority = 50;
      target = "aspmx3.googlemail.com.";
    }
    {
      name = "shatteredsky.net";
      type = "MX";
      priority = 60;
      target = "aspmx4.googlemail.com.";
    }
    {
      name = "shatteredsky.net";
      type = "MX";
      priority = 70;
      target = "aspmx5.googlemail.com.";
    }
    {
      name = "shatteredsky.net";
      type = "CAA";
      tag = "issue";
      target = "letsencrypt.org";
    }
    {
      name = "shatteredsky.net";
      type = "CAA";
      tag = "issuewild";
      target = "letsencrypt.org";
    }
    {
      name = "shatteredsky.net";
      type = "CAA";
      tag = "issue";
      target = "sectigo.com";
    }
    {
      name = "shatteredsky.net";
      type = "CAA";
      tag = "issuewild";
      target = "sectigo.com";
    }
    {
      name = "shatteredsky.net";
      type = "TXT";
      target = "v=spf1 include:_spf.google.com ~all";
    }
    {
      name = "shatteredsky.net";
      type = "TXT";
      target = "MS=30BB13F5818615C579EE9F700DBEFB9421311CDD";
    }
    {
      name = "shatteredsky.net";
      type = "TXT";
      target = "google-site-verification=DKqESyt2ns2qYl0w90qINFgYu49a4b18DEp863rifWg";
    }
    {
      name = "_dmarc.shatteredsky.net";
      type = "TXT";
      target = "v=DMARC1;p=none;rua=mailto:d5325c8a21@rua.easydmarc.us;ruf=mailto:d5325c8a21@ruf.easydmarc.us;fo=1;";
    }
    {
      name = "google._domainkey.shatteredsky.net";
      type = "TXT";
      target = "v=DKIM1; k=rsa; p=MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQCLZJbGPkIgw9FF6vHC8tTkaCgtou5DPfkpFapXkW18U3qz9Owg3BfHUX0wuD3tlSaUfOz+pskfo9SWfUqf1AD/j+VYvHZFGa4vnT671tDnpYVP3MUj2TU1GJaWKRL1jOhr2Omi/9f3vMzcAJ9OIWJQvFsMvRHoGPp3LHn9FeLesQIDAQAB";
    }
    {
      name = "_discord.shatteredsky.net";
      type = "TXT";
      target = "dh=e3208c30f2149eece000c6528b7153db94c9b4ed";
    }
    {
      name = "_leaf.shatteredsky.net";
      type = "TXT";
      target = "id=leaf:9rj9pvdaj447faqyq5fz771hhtwjf1att4m2wa630bdaj3h92hx0";
    }
    {
      name = "_atproto.shatteredsky.net";
      type = "TXT";
      target = "did=did:plc:jrtgsidnmxaen4offglr5lsh";
    }
    {
      name = "_atproto.teq.shatteredsky.net";
      type = "TXT";
      target = "did=did:plc:ziw4csqx45stumkyfubudmpl";
    }
    {
      name = "_atproto.noctuae.shatteredsky.net";
      type = "TXT";
      target = "did=did:plc:dkin7p6vwyn656wajz55wcbl";
    }
    {
      name = "_atproto.api.shatteredsky.net";
      type = "TXT";
      target = "did=did:web:api.shatteredsky.net";
    }
    {
      name = "_atproto.joined-labeler.shatteredsky.net";
      type = "TXT";
      target = "did=did:plc:m6adptn62dcahfaq34tce3j5";
    }
    {
      name = "_domainconnect.shatteredsky.net";
      type = "CNAME";
      target = "connect.domains.google.com.";
    }
    {
      name = "mail.shatteredsky.net";
      type = "CNAME";
      target = "ghs.google.com.";
    }
    {
      name = "mirror.shatteredsky.net";
      type = "CNAME";
      target = "shattered-sky-net.pages.dev.";
      proxied = true;
    }
    {
      name = "quilling.dev";
      type = "CAA";
      tag = "issue";
      target = "letsencrypt.org";
    }
    {
      name = "quilling.dev";
      type = "CAA";
      tag = "issuewild";
      target = "letsencrypt.org";
    }
    {
      name = "quilling.dev";
      type = "CAA";
      tag = "issue";
      target = "sectigo.com";
    }
    {
      name = "quilling.dev";
      type = "CAA";
      tag = "issuewild";
      target = "sectigo.com";
    }
    {
      name = "_8217f9954035bf831aa16dde5fe14300.quilling.dev";
      type = "CNAME";
      target = "_8137bab40c473840ddaffc3b3ad755a8.mhbtsbpdnt.acm-validations.aws.";
    }
    {
      name = "aws.quilling.dev";
      type = "CNAME";
      target = "d7svkds1n06oa.cloudfront.net.";
    }
    {
      name = "www.quilling.dev";
      type = "CNAME";
      proxied = true;
      target = "quilling.dev.";
    }
    {
      name = "quilling.dev";
      type = "TXT";
      target = "v=spf1 -all";
    }
    {
      name = "quilling.dev";
      type = "TXT";
      target = "google-site-verification=9RVrewQas_hw3HA7ghaEMScE6F3H3BgibzamVFi49r0";
    }
    {
      name = "_atproto.quilling.dev";
      type = "TXT";
      target = "did=did:plc:jrtgsidnmxaen4offglr5lsh";
    }
    {
      name = "_atproto.ap.quilling.dev";
      type = "TXT";
      target = "did=did:plc:3onfqn53s24wfqpnqsp7wdiy";
    }
    {
      name = "_atproto.tran.quilling.dev";
      type = "TXT";
      target = "did=did:web:tran.quilling.dev";
    }
    {
      name = "_discord.quilling.dev";
      type = "TXT";
      target = "dh=4e2e1147c55fccb0561db4d31710368b523baf79";
    }
    {
      name = "_dmarc.quilling.dev";
      type = "TXT";
      target = "v=DMARC1; p=reject; sp=reject; adkim=s; aspf=s; rua=mailto:teqed@shatteredsky.net";
    }
    {
      name = "*._domainkey.quilling.dev";
      type = "TXT";
      target = "v=DKIM1; p=";
    }
  ];
}
