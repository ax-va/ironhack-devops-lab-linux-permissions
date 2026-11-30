#!/usr/bin/env bash
# fix.sh - puts every file and folder of /srv/clippy back to a safe state.
# Run it with:  sudo ./fix.sh        (you can run it as many times as you like)
#
# How to fill it in:
#   - Each block below is one row of the table in Round 2 of the lab.
#   - The first block (config/) is done for you as an example. Read it, then do the others the same way.
#   - Three commands are all you need:
#       chown OWNER:GROUP PATH     changes who owns it (the owner) and which group it belongs to
#       chmod MODE PATH            changes what owner, group and others may do (for example 750)
#       chmod -R / chown -R        the same, for a folder AND everything inside it (use with care)
#   - After each block, run  sudo ./fix.sh  and then  sudo ./verify.sh  to see which checks turned green.

set -euo pipefail   # stop at the first error, instead of carrying on and making things worse
B=/srv/clippy       # a short name for the folder, so the lines below stay readable

# --- Example (done for you): config/ holds the secrets -----------------------------
# Goal: the app (group clippy) can read the secrets, nobody else can, only root can change them.
chown root:clippy "$B/config" "$B/config/app.env"   # owner root, group clippy
chmod 750 "$B/config"                               # folder: root rwx, clippy r-x (can enter), others nothing
chmod 640 "$B/config/app.env"                       # file:   root rw-, clippy r-- (can read), others nothing

# --- 1. The top of the tree: /srv/clippy itself and deploy-error.log ------------------
# Goal: only root can change /srv/clippy. The error log belongs to root, group devs, and others cannot read it.

chown root:root "$B"
chmod 755 "$B"  # Only root can modify directory entries; others can list and traverse the directory.

chown root:devs "$B/deploy-error.log"
chmod 640 "$B/deploy-error.log"  # Root can read and write, devs can only read, others have no access.


# --- 2. app/ (the code) ---------------------------------------------------------------
# Goal: root owns all of it. Everyone can walk through the folders (so deploy can reach v1).
#       The app (group clippy) can READ main.py but cannot change it.
# TODO

# --- 3. logs/ -------------------------------------------------------------------------
# Goal: owner clippy, group devs, mode 2775 (the 2 is the SGID bit: new files get the group devs).
#       Every file already inside logs/ (app.log, and any test files you create) must be clippy:devs with mode 664.
# TODO

# --- 4. scripts/ and scripts/deploy.sh -------------------------------------------------
# Goal: owner root, group devs. Developers can run deploy.sh, only root can change it, others nothing.
# TODO

# --- 5. keys/ and keys/deploy_key ------------------------------------------------------
# Goal: owner deploy, group deploy. Only deploy can even look inside keys/. The key file is 600.
# TODO

# --- 6. data/ --------------------------------------------------------------------------
# Goal: owner clippy, group clippy. Only the app can use it.
# TODO

# --- 7. backups/ and backups/dump ------------------------------------------------------
# Goal: owner root, group root. dump must NOT be setuid any more (no 4 in front of its mode).
# TODO

echo "fix.sh finished. Now run: sudo ./verify.sh"
