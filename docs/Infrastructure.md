# SCALE Infrastructure

The SCALE infrastructure has many components and this document aims to provide
complete documentation on all of them.

See also: [SOPs](SOPs.md).

## Table of Contents

* [Broad Overview](#broad-overview)
* [DNS](#dns)
    * [lists.linuxfests.org](#listslinuxfestsorg)
    * [DNSSEC](#dnssec)
    * [SSHFP](#sshfp)
* [Web](#web)
* [Email](#email)
    * [DMARC](#dmarc)
        * [Mailman and DMARC](#mailman-and-dmarc)
* [Registration](#registration)

## Broad Overview

Our infra is primarily made up of EC2 instances. We have:

* `scale-web-centos10` - Our drupal site
* `scale-web-centos10-staging` - Our staging drupal site
* `scale-lists-centos9`` - [Mailman3](https://docs.mailman3.org/en/latest/) for
  our mailing lists and [phplist](https://www.phplist.com/) for our email
  campaigns.  phplist is deprecated and we've moved most things to [hosted
  listmonk](https://listmonk.linuxfests.org/).
* `scale-reg-centos10` - Our registration server which runs
  [scalereg](https://github.com/socallinuxexpo/scalereg). This system is both
  for ticket purchase as well as attendee checkin.

Data is all stored in a variety of RDS instances. This is true for web,
mailman, and reg. Only static content is stored on EC2 instances where
possible.

Our website is fronted by Fastly which does CDN and caching.

Our DNS is hosted in Amazon Route 53 and managed with Terraform in
[scale-tf](https://github.com/socallinuxexpo/scale-tf). See [DNS](#dns).

Our outbound email for lists goes through Mailgun. Mailgun login is via
our Rackspace accounts.

User email is all done via our Google Domain.

## DNS

SCALE has six domains, which are the same site and always carry **identical
records**:

| Domain | Registrar |
|--------|-----------|
| socallinuxexpo.org | Domain.com (Network Solutions) |
| socallinuxexpo.com | Squarespace |
| socallinuxexpo.net | Squarespace |
| southerncalifornialinuxexpo.org | Squarespace |
| southerncalifornialinuxexpo.com | Squarespace |
| southerncalifornialinuxexpo.net | Squarespace |

All six are hosted in Route 53. Their records are defined **once**, in
[scale-tf](https://github.com/socallinuxexpo/scale-tf)'s
`dns_socallinuxexpo.tf`, and applied to all six, so a change made there
applies everywhere and they can't drift apart.

All changes go through a PR to scale-tf: CI posts a `terraform plan` on the
PR, and merging to `main` applies it. Editing these zones in the AWS console
or CLI is **blocked** by an IAM policy on the admins, so don't be surprised
when the console refuses to save. For a genuine emergency, the scale-tf README
describes how to lift the block temporarily. See [Changing
DNS](SOPs.md#changing-dns).

The AWS account also hosts DNS zones for other events (LinuxFests, Texas Linux
Fest, SunSecCon, Cloud Native Days). Those aren't SCALE's and aren't managed
by scale-tf.

### lists.linuxfests.org

The exception to all of the above: our mailing lists live at
**lists.linuxfests.org**, in the linuxfests.org zone, which isn't one of
SCALE's domains and isn't in scale-tf. Its records are the real DNS for
Mailman and its mail flow:

* `lists` A/AAAA, pointing at `scale-lists-centos9`
* `lists` MX and SPF
* `_dmarc.lists` DMARC
* the Mailgun DKIM keys, `smtp._domainkey.lists` and
  `mg2026._domainkey.lists` (see [Email](#email))

These are the one place we still edit DNS **by hand**, in the Route 53
console (the console block doesn't cover the linuxfests.org zone). Take care:
a mistake here breaks mail delivery for every list, and there's no PR plan to
catch it.

(`lists.socallinuxexpo.org` also exists in the SCALE zones and points at the
same host, but mail and Mailman use the linuxfests.org name.)

### DNSSEC

All six zones are signed by Route 53, with one KMS key shared between them
and a key-signing key per zone. A DNSSEC chain needs a DS record at the
registrar too:

* socallinuxexpo.com, socallinuxexpo.net, and the three
  southerncalifornialinuxexpo domains have their DS records in place and
  validate.
* socallinuxexpo.org does **not** have a DS record yet, so resolvers treat it
  as unsigned. TODO: get access to the Domain.com account and add it. The
  values to enter are in Route 53 (hosted zone → DNSSEC signing → "View
  information to create DS record"); `dnssec.tf` in scale-tf has a CLI
  one-liner for them too.

DNSSEC problems alert the scale-infra list via CloudWatch alarms (one pair
per zone), also defined in scale-tf.

Rotating a key-signing key, or moving a domain to a different registrar or
DNS provider, involves the DS record and can take the domain offline for
validating resolvers if done in the wrong order. Read the comments in
scale-tf's `dnssec.tf` first.

### SSHFP

Our hosts' SSH host keys are published as SSHFP records, so with DNSSEC,
`ssh -o VerifyHostKeyDNS=yes` can verify a host without trusting it on first
use:

| Name | Host |
|------|------|
| `scale-web-origin` | `scale-web-centos10` |
| `www-staging` | `scale-web-centos10-staging` |
| `lists` | `scale-lists-centos9` |
| `reg` (and `register`, a CNAME to it) | `scale-reg-centos10` |

Only the RSA host keys are published. The hosts also get an
`mldsa44-ed25519` key from chef once their OpenSSH supports it, but there's no
SSHFP algorithm number for that key type yet, so it can't be published.

The `lists` SSHFP record is only under the SCALE domains
(`lists.socallinuxexpo.org` etc.), not `lists.linuxfests.org`, and the
linuxfests.org zone isn't DNSSEC-signed, so SSHFP there wouldn't validate
anyway. To verify the lists host via DNS, ssh to `lists.socallinuxexpo.org`.

When a host is rebuilt or its host keys change, its SSHFP record must be
updated, or `VerifyHostKeyDNS` will warn about a mismatch. See [Updating SSHFP
records](SOPs.md#updating-sshfp-records).

## Web

Our web servers are running Drupal 10 on CentOS 10. They are fronted by Fastly
which does CDN and caching. We have a staging environment for testing changes
before they go live.

The code all lives in
[scale-drupal](https://github.com/socallinuxexpo/scale-drupal).

There is additional static stuff under
`/home/drupal/scale-drupal/web/sites/default/files`, which is not only images
and the like but also all of the pdfs and images people upload to the site.

These files are backed up to S3 bucket called `scale-drupal-backups` nightly
via cron.

There is an RDS cluster `scale-drupal-newsite` that holds the database for the
production site (as well as `scale-drupal-newsite-staging1` for the staging
site).

## Email

Email is a bit complicated for us, there are many components:

* Google email
* Mailman / lists
* Listmonk / campaigns
* Paypal receipts

We have several DKIM keys in use to sign email.

| Domain | Selector | Where | Info |
|--------|----------|-------|------|
| socallinuxexpo.org | gmail | Google | Used for all email sent via Google Workspace. |
| socallinuxexpo.org | google | Google | 2048-bit key, published but not yet active (TODO: switch from gmail) |
| socallinuxexpo.org | krs | Mailgun | Used by mailgun to sign all email sent via mailgun that uses the socallinuxexpo.org domain. Primarily used by Listmonk. |
| socallinuxexpo.org | mg2026 | Mailgun | New key to supersede krs |
| socallinuxexpo.org | s955060 | SMTP2GO | Third-party sender, owner unknown (TODO: identify). Key is a CNAME to dkim.smtp2go.net, managed by SMTP2GO; also em955060 (return path) and link (click tracking) CNAMEs. |
| lists.linuxfests.org | smtp | Mailgun | Used by mailgun to sign all email sent via mailgun that uses the lists.linuxfests.org domain. This is specifically for mailman. |
| lists.linuxfests.org | mg2026 | Mailgun | New key to supersede `smtp` |
| linuxfests.org | google | Google | Google Workspace for linuxfests.org |
| linuxfests.org | mailo | Mailgun | |


Mail can flow through several different paths:

* Normal user email from outside to SCALE
    * External user's email provider -> Google (SCALE domain) -> SCALE user
* Email to one of our lists
    * External user's email provider -> Mailman -> Mailgun -> List subscribers
* Email campaigns
    * Listmonk -> Mailgun -> List subscribers
* Paypal receipts (come from `linuxfests.org`)
    * Paypal -> User

### DMARC

As it stands our DMARC policy is `p=quarantine`, but we're working towards actual
enforcement. We have SPF and DKIM setup for all domains, but active work is
ongoing for DMARC alignment.

We currently use [Dmarcian](https://us.dmarcian.com/) for DMARC reporting and
analysis. Though as of February 2026, we're also sending reports to Mailgun
to evaluate their DMARC reporting as well.

#### Mailman and DMARC

Since mailman modifies emails, in order to pass DMARC checks, we configure
mailman to always change the From to the list address. This means that when
mailgun signs it, DMARC will look at the signature for lists.linuxfests.org
instead of any other signature on it.

At the time of writing we also strip all DKIM and ARC headers from incoming
email to mailman to avoid any confusion about which signature should be used
for DMARC.

## Registration

Our registration system is called scalereg and is open source. It is written in
Python3.

Its data is entirely in the `scale-reg` RDS instance.

It's worth noting that we host Registration for other conferences, and that
data is in `linuxfests-regdb`. SCALE's Infra team does not have access to the
Linusfests reg server, only the SCALE one.

There is a development database called `scalereg-dev-db`.
