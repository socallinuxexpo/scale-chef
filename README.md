scale-chef
==========

[![Lint](https://github.com/socallinuxexpo/scale-chef/actions/workflows/lint.yml/badge.svg)](https://github.com/socallinuxexpo/scale-chef/actions/workflows/lint.yml)

This main README documents Chef, but you probably also want to read our [Infrastructure](docs/Infrastructure.md) doc.

Getting started
---------------

You can also manually bootstrap a node by cloning the repo into
/var/chef/repo and running:

```
/var/chef/repo/scripts/chef_bootstrap.sh
```

You can then run chef with:

```
chefctl -i
```

This is heavily based on the [facebook cookbooks](https://github.com/facebook/chef-cookbooks).

To get the webserver up and running, get a copy of the dynamic content (the
stuff under `httpdocs/sites/default/files`), copy it to
`/home/drupal/scale-drupal/httpdocs/sites/default/files` and make sure it's
owned by `root:apache`. Also get a copy of the static websites (`webroot`),
put it under `/home/webroot` and make sure it's owned by `root:root`.

To get the database up and running, get a dump, add

```
mysqladmin create scale_drupal
zcat /vagrant/SCALE14x-2016-04-24T17-26-57.mysql.gz | mysql -U scale_drupal
```

then setup a grant for the drupal user with (inside of `mysql -U mysql`):

```
GRANT ALL PRIVILEGES ON drupal.* TO 'drupal'@'scale-www1' IDENTIFIED BY 'thisisadevpassword' WITH GRANT OPTION;
```

To not get redirects you should edit
`/home/drupal/scale-drupal/httpdocs/.htaccess` and remove the www rewrite
rules. The cookbooks assume you are in dev mode if there are no prod secrets,
but if you are testing with prod secrets you can force no redirects by touching
`/etc/no_prod_redirects`

Testing Changes
---------------

You'll need to setup your environment. Run `./scripts/setup_dev.sh` to do so.

We use [Taste Tester](https://github.com/facebook/taste-tester/) for testing
changes. We have a wrapper for our specific settings. From the root of the
repo, you can run:

```
./scripts/tt test -s <host>
```

Then run `chefctl -i` on that host. You should put the results of your test in the PR.

To update your code on your taste-tester instance do:

```
./scripts/tt upload
```

Tests expire after an hour of idle and revert back to prod, but you can explicitly
untest with:

```
./scripts/tt untest -ys <hsot>
```

### Test Kitchen

Every PR does a first run of each tier (`lists`, `reg`, and `web`) in a
container. To do the same locally, run any of these:

```bash
kitchen list
kitchen test web
```

There are no secrets in there, so anything which needs them, like the databases
or restoring from backups, isn't tested.

Production secrets
------------------

Secrets are stored in 1Password, and manually added to `/etc/chef_secrets`,
which we access through `pd_lsecrets`.

Any secrets added to `/etc/chef_secrets` will appear in `node['pd_lsecrets']`
with the key lowercased. For example:

```text
FOO='mysekret'
```

Will be available in `node['pd_lsecrets']['foo']`.

For the webserver, if you touch `/etc/httpd/need_dev_keys`, Chef will create
self-signed certs for you.

Making a new cookbook
---------------------

In the cookbooks directory:

```bash
chef generate cookbook -I apachev2 -g ../generators <name of cookbook>
```
