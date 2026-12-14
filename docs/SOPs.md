# Standard Operating Procedures (SOPs)

## Table of Contents

* [Changing DNS](#changing-dns)
* [Updating SSHFP records](#updating-sshfp-records)
* [Decomissioning an EC2 Instance](#decomissioning-an-ec2-instance)
* [Decomissioning an RDS Database](#decomissioning-an-rds-database)
* [Decomissioning a non-RDS (local) Database](#decomissioning-a-non-rds-local-database)

## Changing DNS

DNS for SCALE's domains is managed in
[scale-tf](https://github.com/socallinuxexpo/scale-tf), not in the AWS
console (which will refuse to save). See [DNS](Infrastructure.md#dns) for the
background.

The one exception is the mailing list host, **lists.linuxfests.org**, which is
in the linuxfests.org zone and is still edited by hand in the Route 53
console. See [lists.linuxfests.org](Infrastructure.md#listslinuxfestsorg).

* Create a branch **in the scale-tf repo itself**, not a fork: CI can't get
  AWS credentials for PRs from forks, so their plan fails.
* Edit `socallinuxexpo_records` in `dns_socallinuxexpo.tf`. One entry per
  record, keyed `"<name> <TYPE>"` with `@` for the apex; the scale-tf README
  has examples. The change applies to all six domains.
* Open a PR. CI comments with the `terraform plan`: read it, and make sure it
  only touches what you meant to.
* Once approved, merge. CI applies it within a couple of minutes.

If CI is broken and DNS must change right now, follow "Emergency DNS changes"
in the scale-tf README, and put the change in a PR immediately afterwards, or
the next apply will revert it.

## Updating SSHFP records

When a host is rebuilt or its SSH host keys change:

* On the host, run
  `ssh-keygen -r <name> -f /etc/ssh/ssh_host_rsa_key.pub` and take the line
  with `SSHFP 1 2` (RSA, SHA-256).
* Update that host's `"<name> SSHFP"` entry in scale-tf's
  `dns_socallinuxexpo.tf`, and [change DNS](#changing-dns) as usual.

## Decomissioning an EC2 Instance

* Stop the instance
   * Choose the instance, and then `Actions` -> `Instance State` -> `Stop`
   * Wait for the instance to stop
* In most case, it makes sense to wait one week to ensure it wasn't unexpectedly needed.
* Terminate the instance
   * Choose the instance, and then `Actions` -> `Instance State` -> `Terminate`
   * Wait for the instance to terminate
* Remove its DNS records (A, AAAA, SSHFP, and anything pointing at them) in
  scale-tf; see [Changing DNS](#changing-dns)

## Decomissioning an RDS Database

* Take a Snapshot of the database
   * Choose the "Regional Cluster" and then `Actions` -> `Take Snapshot`
   * Name the snapshot something like "<name-of-db>-decomission-<YYYY>-<MM>-<DD>",
      i.e. "scale-drupal-decomission-2024-06-01"
* Wait for the snapshot to complete
* Delete the database instance
   * Delete protection is probably on ("delete" is grayed out in the `Actions` menu), so you must modify the cluster and disable delete protection
   * Then choose the cluster, and Action -> Delete
      * For some DB types, you may have to start at the bottom and delete instances before you can delete the cluster.
   * When it asks if you want to take a final snapshot, choose "no" (you took one above, right?)

### Decomissioning a non-RDS (local) Database

We don't have any of these at the moment, but if we ever do then the correct
process would be to do a dump (mysqldump or similar), gzip it, and put it into
S3.
