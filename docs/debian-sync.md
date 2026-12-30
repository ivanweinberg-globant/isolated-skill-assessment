# Copy this repo into WSL Debian `$HOME/repos`

This Coda session can write the Windows tree at:

`C:\Users\ivan.weinberg\repos\isolated-skill-assessment`

It cannot reliably invoke Debian because the default `wsl` launcher in this
environment reports no installed distribution. You copy the tree from a
Debian shell you already have.

## One-liner (from Debian)

```sh
mkdir -p "$HOME/repos"
rsync -a --delete --exclude '.git' \
  /mnt/c/Users/ivan.weinberg/repos/isolated-skill-assessment/ \
  "$HOME/repos/isolated-skill-assessment/"
```

If `rsync` is missing:

```sh
mkdir -p "$HOME/repos/isolated-skill-assessment"
cp -a /mnt/c/Users/ivan.weinberg/repos/isolated-skill-assessment/. \
  "$HOME/repos/isolated-skill-assessment/"
```

## Copy the quarantine ZIP into Debian (copy, not a bind of Downloads)

```sh
mkdir -p "$HOME/quarantine"
cp -p /mnt/c/Users/ivan.weinberg/skill-quarantine/ai-fluency-evidence-pack.zip \
  "$HOME/quarantine/ai-fluency-evidence-pack.zip"
sha256sum "$HOME/quarantine/ai-fluency-evidence-pack.zip"
```

Do **not** analyze `/mnt/c/Users/ivan.weinberg/Downloads/...` in place.

## Make scripts executable

```sh
cd "$HOME/repos/isolated-skill-assessment"
chmod +x install/install.sh scripts/*.sh isolation/podman/*.sh isolation/disposable-vm/*.sh
./scripts/self-check.sh
```

## Run the Linux tests

```sh
cd "$HOME/repos/isolated-skill-assessment"
./scripts/inspect.sh \
  --archive "$HOME/quarantine/ai-fluency-evidence-pack.zip" \
  --out ./evidence

# Rootless Podman (image build may need network once)
./isolation/podman/run-inspect.sh \
  --archive "$HOME/quarantine/ai-fluency-evidence-pack.zip" \
  --out ./evidence

# Disposable VM — expected to exit 2 unless ISA_VM_IMAGE is set
./isolation/disposable-vm/run-inspect.sh \
  --archive "$HOME/quarantine/ai-fluency-evidence-pack.zip" \
  --out ./evidence
```

Paste the three command outputs back into Coda so the evidence pack can be filled.
