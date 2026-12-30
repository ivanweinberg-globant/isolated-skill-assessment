# VirtualBox fallback

Use when Sandbox and Hyper-V are unavailable.

1. Create a new VM from a trusted ISO you already have.
2. Host-only or **no NIC** for the first pass.
3. Snapshot before introducing the ZIP.
4. Transfer the archive with a dedicated shared folder that contains
   **only** the ZIP copy.
5. Do not install Guest Additions from an untrusted archive.
6. Restore the snapshot or delete the VM when finished.
