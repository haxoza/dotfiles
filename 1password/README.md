# Private settings

`sync.py` manages manual 1Password snapshots of gitignored settings files.
Install Python 3 (available through Homebrew) and the `1password-cli` cask, then
unlock 1Password and enable its CLI integration. GnuPG and Git are also needed to
restore the signing key. YAML parsing uses PyYAML bundled with Dotbot; initialize
submodules with `git submodule update --init --recursive` after cloning.

## Bootstrap the private map

Find the `machines.local.yaml` Document in the Dotfiles vault. Its notes contain
machine-specific setup and recovery details. From a fresh checkout, run:

```bash
op document get machines.local.yaml --vault Dotfiles \
  --out-file 1password/machines.local.yaml --file-mode 0600
```

Keep this gitignored file private. The map contains the account, vault, item
and attachment IDs, agent allowlists and manual recovery paths. Routine sync
excludes the map itself. After changing it, update the existing Document and
verify the attachment, preserving the notes:

```bash
op document edit machines.local.yaml 1password/machines.local.yaml \
  --vault Dotfiles --file-name machines.local.yaml &&
  op document get machines.local.yaml --vault Dotfiles | cmp - 1password/machines.local.yaml
```

## Routine commands

Run from the repository root:

```bash
./1password/sync.py status
./1password/sync.py restore
./1password/sync.py update
./1password/sync.py restore-gpg
./1password/sync.py --machine machine-1 status
```

The script also works by full path from any directory. To remember the machine
for this checkout, put its alias on a single line in the root `.machine` file:

```bash
printf '%s\n' machine-2 > .machine
```

This gitignored file is a repository-wide machine selector, available to other
tools too. Selection order is `--machine <alias>` (before the command), then
`.machine`. Every command requires a machine selection, including `restore-gpg`;
there is no default. A missing, invalid, or unknown machine selection stops the
command before vault access. Every file command prints its selected alias.
`status` compares bytes and reports `unchanged`, `modified`, or `missing` locally. If a vault read fails,
it reports `unavailable` and exits unsuccessfully. No file contents appear unless
you add `--diff` to `status` or `update`; that option can print secrets to your
terminal. `update` previews the changed paths, asks once, uploads private
snapshots of modified local files, and downloads each Document to verify exact
byte equality. Before uploading, it checks that both local files and their vault
Documents still match the reviewed snapshots. Missing local files are not
uploaded. The commands do not run automatically.

`restore` downloads every Document into a private temporary directory before
writing anything. It refuses to overwrite any existing local file, creates
new files with mode `0600`, and removes files it created if a later local write
fails. Review paths, trust, and permissions before running `./install`.
To add a newly managed file to an existing installation, use
`restore --only <repo-relative-path>`; repeat `--only` to restore several files.
Only routine files mapped for the selected machine are accepted, and the same
no-overwrite rule applies to selected files.

SSH host rules are private per machine. Agent-backed keys are native SSH Key
items, outside this Document snapshot workflow. Encrypted local keys can be
stored as Documents in `recovery_files` on either machine; routine sync never
restores or updates them. Public-key Documents retained in the vault are also
outside routine sync. See
[SSH setup and recovery](../ssh/README.md).

An alias with an empty `files` list reports that no files are configured and
makes no vault changes. `recovery_files` are recorded for manual recovery and
are never processed by `status`, `restore`, or `update`.

The account ID is in `machines.local.yaml`. Override it with `--account <account-id>`
**before** the command. For offline tests or a different map, pass
`--config <path>` before the command. Find IDs using
`op account list --format=json` (`account_uuid`) and
`op vault list --account <account-id> --format=json` (`id`). Document IDs
are read from the selected machine entry.

The app-writable `~/.codex/config.toml` is not backed up in 1Password. Its sources
are `codex/common.toml`, `codex/config.machine-*.toml`, and the gitignored
`codex/trusted.local.toml`; the routine private backup covers only the local
source. Reconcile app-written changes with `make export` in `codex/` before
merging; keep live and legacy generated backups. See the [Codex workflow](../codex/README.md).

After restoring settings, run `./1password/sync.py restore-gpg` to import the
shared signing key. It always reads the shared GPG vault in `machines.local.yaml`,
regardless of the selected machine alias. The expected fingerprint comes from
the configured vault field and must match `user.signingkey` in the local Git
config. Both attachments are checked in a temporary keyring before import. The
routine `update` command never changes the GPG item or its attachments. The GPG
passphrase is stored in the same vault item if prompted.
