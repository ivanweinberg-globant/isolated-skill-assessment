# Windows Sandbox adapter

Preferred isolation on a Windows host.

1. Enable the **Windows Sandbox** optional feature. A reboot may be required.
2. Copy only the ZIP into a quarantine folder (for example
   `C:\Users\ivan.weinberg\skill-quarantine`).
3. Copy `assess.wsb.template` to `assess.wsb` and replace `HOST_QUARANTINE_DIR`.
4. Launch the `.wsb` file.
5. Inside the sandbox, copy the ZIP to a sandbox-local directory, then list it
   (`tar -tf` or PowerShell `ZipFile::OpenRead`) before any extract.
6. Discard the sandbox. Use a **new** sandbox if you later need runtime tests.

Do not enable networking in the first sandbox.
