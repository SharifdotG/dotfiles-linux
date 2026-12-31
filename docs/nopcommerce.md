# nopCommerce

The `nopcommerce` step installs what 4.80, 4.90 and 5.00 need: .NET SDK 9 and 10 side by side, higher file watch limits, and a password for SQL Server. PostgreSQL comes from the `dev` step.

| Part | Where |
| --- | --- |
| .NET SDKs | `~/.dotnet`, from [lists/dotnet.txt](../lists/dotnet.txt); `update-all` updates them |
| PostgreSQL 18 | `localhost:5434` |
| SQL Server 2022 | `127.0.0.1,14333`, user `sa`, in Docker; it only runs when you start it |
| SQL Server password | `~/.config/nopcommerce/mssql.env` |

nopCommerce 4.80 targets .NET 9, so .NET 8 is not needed. To work on 4.70, add `8.0` to the top of `lists/dotnet.txt` and run `./install.sh nopcommerce`.

Ubuntu's own `dotnet-sdk-10.0` package is not used: it stops at 10.0.1xx, and the `global.json` of 5.00 asks for 10.0.4xx.

## Every day

Run `nop` anywhere inside a checkout:

```bash
nop run                          # build and start on http://localhost:5000
nop run --port 5480 --no-build   # another port, without building
nop build
nop clean                        # delete bin, obj and built plugins
nop filter Payments.Manual       # load only the core and these plugins
nop filter --off                 # back to the whole solution
nop sql start                    # also: stop, status, shell
```

With 16 GB of RAM, use a filter when you work on a few plugins.

## Bring code over from Windows

Clone from GitHub, then copy only what git doesn't have. Don't copy whole folders: `bin` and `obj` are Windows builds, and a git worktree stores the Windows path of its main repo.

1. On Windows, push every branch and look for work that is only there:

   ```bash
   git status --short
   git stash list
   git log --branches --not --remotes --oneline
   ```

2. On Linux, clone once and add a worktree per version. They share one history, which saves several GB:

   ```bash
   gh auth login
   git clone https://github.com/OWNER/REPO.git ~/Code/nop-4.90
   cd ~/Code/nop-4.90
   git worktree add ../nop-5.00 BRANCH
   ```

3. Copy the rest over Wi-Fi: uncommitted work, and the files git ignores, such as `App_Data`, uploaded pictures and `.claude`. On Linux, let the other PC in and look up the address:

   ```bash
   sudo apt install openssh-server
   hostname -I
   ```

   Then, for each checkout, in **Git Bash** on Windows (PowerShell would damage the stream):

   ```bash
   cd /d/Code/CHECKOUT
   git ls-files -z -o -m \
     | grep -zvE '(^|/)(bin|obj|node_modules|bundles|thumbs|__pycache__)/|Nop\.Web/Plugins/|\.claude/worktrees/' \
     | tar --null -T - -cf - | ssh USER@ADDRESS 'tar -xf - -C ~/Code/CHECKOUT'
   ```

   The Linux checkout must be on the same commit, because changed files overwrite the ones there. When everything is over: `sudo apt purge openssh-server`.

4. If you copied `appsettings.json`, run `nop setup` once to fix its Windows paths. Then `nop run`; a checkout without one opens the nopCommerce installer.

File names are case-sensitive on Linux. A view, image or stylesheet that loads on Windows but gives a 404 here usually differs from its link only in upper and lower case.

## Databases

For a new store, create an empty database and give its details to the installer:

```bash
sudo -u postgres psql -p 5434 -c '\password postgres'   # once
sudo -u postgres createdb -p 5434 nop_500
```

## Bring databases over

### PostgreSQL

Dump each database on its own. A `pg_dumpall` file can't be restored as it is, because it asks for Windows language settings that Linux doesn't have.

```bash
# On Windows
pg_dumpall -U postgres -p 5434 --globals-only -f roles.sql
pg_dump -U postgres -p 5434 -Fc -f STORE.dump STORE

# On Linux; roles.sql also brings the postgres password, so appsettings.json keeps working
sudo -u postgres psql -p 5434 < roles.sql
sudo -u postgres createdb -p 5434 -T template0 STORE
sudo -u postgres pg_restore -p 5434 -d STORE < STORE.dump
```

`role "postgres" already exists` is expected. To set a password by hand: `sudo -u postgres psql -p 5434 -c '\password postgres'`.

### SQL Server

```bash
# On Windows, with the old container running
docker exec -it OLD_CONTAINER bash -c 'SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -Q "BACKUP DATABASE [STORE] TO DISK = N'\''/var/opt/mssql/data/STORE.bak'\'' WITH COMPRESSION, COPY_ONLY"'
docker cp OLD_CONTAINER:/var/opt/mssql/data/STORE.bak .

# On Linux
nop sql start
docker cp STORE.bak nop-sql:/var/opt/mssql/data/
docker exec -u root nop-sql chown mssql /var/opt/mssql/data/STORE.bak
nop sql shell
```

Then, at the `1>` prompt:

```sql
RESTORE DATABASE [STORE] FROM DISK = N'/var/opt/mssql/data/STORE.bak';
GO
```

To keep the password that is already in `appsettings.json`, put it in `~/.config/nopcommerce/mssql.env` before the first `nop sql start`. SQL Server only reads it then.
