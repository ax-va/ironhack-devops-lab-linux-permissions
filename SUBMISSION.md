# Submission

Fork URL: <!-- paste the URL of your fork here -->

## Files to commit

- [ ] `fix.sh`: your fix as a script, committed to the repo

## Questions

Answer in your own words. Where a question asks for output, paste it in a code block.

### Q1. List at least six problems you found. For each: the path, what was wrong, and the risk.

**Your answer:**

Used:
```
$ ls -la /srv/clippy
$ ls -la /srv/clippy/config
$ ls -la /srv/clippy/keys
$ ls -la /srv/clippy/scripts
$ sudo find /srv/clippy -perm -o+w
$ sudo find /srv/clippy -perm /6000
$ ls -l /srv/clippy/backups/dump
```

1. `/srv/clippy`

    Owner/Group/Permissions: intern:intern 755 (rwxr-xr-x).

    The owner is wrong.

    The intern can create, remove, and rename in the application directory structure.

2. `/srv/clippy/config/app.env`

    Owner/Group/Permissions: intern:intern with 666 (rw-rw-rw-) instead of root:clippy with 640 (rw-r-----).

    Any local user can read credentials and modify the configuration.

3. `/srv/clippy/keys/deploy_key`

    Owner/Group/Permissions: intern:intern 644 (rw-r--r--).

    Unauthorized users can read the private key.

4. `/srv/clippy/scripts/deploy.sh`

    Owner/Group/Permissions: intern:intern 644 (rw-r--r--).

    The intern can modify the deployment script, and developers cannot execute it directly.

5. `/srv/clippy/app/releases`

    Owner/Group/Permissions: intern:intern 700 (rwx------).

    Developers cannot traverse the directory to access the release.

6. `/srv/clippy/app/releases/v1/main.py`

    Owner/Group/Permissions: intern:intern 666 (rw-rw-rw-).

    Users who can reach the file can modify the application code.

7. `/srv/clippy/logs`

    Owner/Group/Permissions: root:root 777.

    Any local user can create, delete or replace log entries in the directory.

8. `/srv/clippy/data`

    Owner/Group/Permissions: root:root 755 (rwxr-xr-x).

    The application user cannot write to its own data directory, while other users can access the directory.

9. `/srv/clippy/deploy-error.log`

    Owner/Group/Permissions: intern:intern 644 (rw-r--r--).

    The intern can modify the error log, and other users can read it.

10. `/srv/clippy/backups/dump`

    Owner/Group/Permissions: root:root 4755 (rwsr-xr-x)

    The SUID bit is unnecessarily set on a root-owned binary. 
    Any local user with access to the binary can execute it with the effective UID of root.

    This creates a potential privilege escalation risk if the binary contains a vulnerability.

### Q2. `deploy` got `Permission denied` even though the script's own permissions looked fine. Which tool showed you the real cause, and what was it? Paste the output that proves it.

**Your answer:**

Check the script's path with permissions/owners/groups:

```
$ sudo -u deploy namei -l /srv/clippy/app/releases/v1/main.py
f: /srv/clippy/app/releases/v1/main.py
drwxr-xr-x root   root   /
drwxr-xr-x root   root   srv
drwxr-xr-x intern intern clippy
drwxr-xr-x intern intern app
drwx------ intern intern releases
                          v1 - Permission denied
```

The parent directory "releases" was owned by intern:intern and had permissions 700.

The `deploy` user did not have execute (traversal) permission on this directory 
and therefore could not reach the file.

### Q3. Explain the SGID bit on a directory in your own words. What happened to a file created in `logs/` before and after you set it?

**Your answer:**

- Before:
    ```
    $ ls -ld /srv/clippy/logs
    drwxrwxrwx 2 root root 4096 Nov 30 16:52 /srv/clippy/logs
    $ sudo -u clippy touch /srv/clippy/logs/test1
    [sudo: authenticate] Password:
    $ ls -l /srv/clippy/logs/test1
    -rw-r--r-- 1 clippy clippy 0 Nov 30 18:31 /srv/clippy/logs/test1       
    ```

- Executing the following chunk from `fix.sh`:
    ```
    chown -R clippy:devs "$B/logs"  # Set ownership recursively
    chmod 2775 "$B/logs"  # Enable SGID and group write access.
    # Find all regular files:
    # find /srv/clippy/logs -type f
    # Substitute the found files and process by batches:
    find "$B/logs" -type f -exec chmod 664 {} +  # Set permissions on files only.
    ```

- After:
    ```
    $ sudo -u clippy touch /srv/clippy/logs/test2
    ls -ld /srv/clippy/logs
    ls -l /srv/clippy/logs/test1 /srv/clippy/logs/test2
    drwxrwsr-x 2 clippy devs 4096 Nov 30 22:02 /srv/clippy/logs
    -rw-rw-r-- 1 clippy devs 0 Nov 30 18:31 /srv/clippy/logs/test1
    -rw-r--r-- 1 clippy devs 0 Nov 30 22:02 /srv/clippy/logs/test2
    ```

- The SGID (Set Group ID) bit on a directory ensures 
that newly created files inherit the group of the parent directory 
instead of the primary group of the user who creates them.

- This mechanism is useful for collaboration because 
newly created files automatically belong to a shared group.

- SGID controls group inheritance but does not automatically grant group write permissions.

### Q4. Paste the output of `sudo ./verify.sh` after running your `fix.sh`. It must end with **ALL CHECKS PASSED**.

**Your answer:**
```
== Secrets ==
PASS  intern can NOT read config/app.env
PASS  clippy (the app) CAN read config/app.env
PASS  config/app.env is root:clippy with mode 640
PASS  config/ can be entered by clippy only (750 root:clippy)
== Logs ==
PASS  logs/ is clippy:devs with SGID (2775)
PASS  a file clippy creates in logs/ gets group devs
PASS  deploy (in devs) can read the logs
PASS  intern can NOT write to logs/
== Deployment ==
PASS  deploy can walk into app/releases/ and list v1
PASS  deploy can execute scripts/deploy.sh
PASS  nobody but root can modify scripts/deploy.sh
PASS  clippy can read main.py but NOT modify it
== Keys ==
PASS  keys/deploy_key is deploy:deploy with mode 600
PASS  intern can NOT read the private key
== Data and backups ==
PASS  clippy can write to data/
PASS  intern can NOT read data/
== Whole tree ==
PASS  no world-writable files or directories
PASS  no setuid or setgid files

ALL CHECKS PASSED (18/18)
```
### Q5. Now run `sudo ./panic.sh` and then `sudo ./verify.sh` again. Paste the output, then explain why `chmod -R 777` is never the fix: name two concrete problems `verify.sh` reported.

**Your answer:**
```
$ sudo ./panic.sh
Running the infamous quick fix: chmod -R 777 /srv/clippy
Done. The deploy works now. What could possibly go wrong?
$ sudo ./verify.sh
== Secrets ==
FAIL  intern can NOT read config/app.env
PASS  clippy (the app) CAN read config/app.env
FAIL  config/app.env is root:clippy with mode 640
FAIL  config/ can be entered by clippy only (750 root:clippy)
== Logs ==
FAIL  logs/ is clippy:devs with SGID (2775)
PASS  a file clippy creates in logs/ gets group devs
PASS  deploy (in devs) can read the logs
FAIL  intern can NOT write to logs/
== Deployment ==
PASS  deploy can walk into app/releases/ and list v1
PASS  deploy can execute scripts/deploy.sh
FAIL  nobody but root can modify scripts/deploy.sh
FAIL  clippy can read main.py but NOT modify it
== Keys ==
FAIL  keys/deploy_key is deploy:deploy with mode 600
FAIL  intern can NOT read the private key
== Data and backups ==
PASS  clippy can write to data/
FAIL  intern can NOT read data/
== Whole tree ==
FAIL  no world-writable files or directories
PASS  no setuid or setgid files

11 CHECK(S) FAILED (7 passed)
```

Running `chmod -R 777` caused 11 out of 18 security checks to fail.

Although the deployment script can be executed, this approach introduces serious security problems:

1. Confidentiality violation

    For example, the user intern can now read `config/app.env` 
    and access confidential information, 
    including database credentials and API keys.

2. Integrity violation

    For example, users other than root can now modify `scripts/deploy.sh`. 
    This allows unauthorized changes to the deployment process.

The command `chmod -R 777` violates the principle of **least privilege** 
because it grants read, write and execute permissions to everyone, 
regardless of their actual responsibilities.

Instead of granting unrestricted access, 
we should identify the cause of the permission error 
and assign only the necessary permissions.

### Q6. **Tear down.** Paste the output of `sudo ./verify-teardown.sh`. It must end with **TEARDOWN VERIFIED**.

**Your answer:**

```
$ sudo ./teardown.sh
Lab environment removed.
$ sudo ./verify-teardown.sh
PASS  user clippy is gone
PASS  user deploy is gone
PASS  user intern is gone
PASS  group devs is gone
PASS  /srv/clippy is gone

TEARDOWN VERIFIED (5/5)
```
