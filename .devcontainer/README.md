# devcontainer with a Valet sidecar

The container you and your agents work in (`dev`) has **no route out and no GitHub credential**. Everything goes through a [Valet](https://github.com/xcwds/valet) sidecar:
- **git:** GitHub remotes are rewritten to Valet, both `https://github.com/…` and SSH forms like `git@github.com:…`, so an SSH origin from your host works unchanged. Valet pushes and fetches with a short-lived upstream token.
- **MCP:** GitHub tools for Claude Code.
- **HTTPS:** a proxy limited to the hosts in `valet/valet.yaml`.

Every action is checked against Valet's policy for the job's role and recorded in its audit log.

```
              agentnet (internal, no route out)        egress
  ┌─────┐                    ┌───────┐                    ┌──────────────┐
  │ dev │ ── git, MCP, ───▶  │ valet │ ── upstreams ───▶  │ GitHub, npm, │
  └─────┘    HTTPS proxy     └───────┘   admin port here  │ model API, … │
                                 ▲                        └──────────────┘
          valet-init, valet-enroll (one-shot, egress only)
```

## Use it

1. **Choose an upstream** in `valet/connectors.yaml`. Without one, Valet runs but has no GitHub. For a member of an org's GitHub App, `auth: user` needs only the App's client ID.
2. **Set the job** in `valet/job.env`: the role, the repositories and how long it lasts.
3. **Open the folder in VS Code and run "Reopen in Container"**, or run `devcontainer up --workspace-folder .`. Before `dev` starts:
   - `valet-init` makes Valet's master key, once.
   - `valet-enroll` creates the job and leaves a one-time code.
   - When `dev` starts, `valet-setup` exchanges the code for the job's session and points git, the proxy and MCP at Valet.
4. **Link your GitHub account** (with `auth: user`) from the host, once:

   ```sh
   .devcontainer/valet.sh account link github
   ```

`.devcontainer/valet.sh` runs the `valet` CLI in the sidecar. The admin port isn't published, and `dev` can't reach it. For example:
- `job list`;
- `audit tail`;
- `secrets set NAME < file`;
- `account list`.

To use this in another project, copy `.devcontainer/` into it and change `VALET_REPOS`.

## How it behaves

- **The job survives restarts.** `valet-enroll` keeps the current job while it's active.
  - When the job ends (by default after 8 hours, or when you revoke it), restart the devcontainer to get a new job. If the job's session token is lost, the old job is revoked and replaced.
  - Only one job is active at a time.
- **The admin token never enters `dev`.** It lives in the `valet-data` volume, which only Valet and the one-shot helpers mount. `dev` sees the one-time code, then its session token.
- **No fixed subnets or host ports,** so several projects can each run their own sidecar.
- **Volumes:**
  - `valet-data`: Valet's database, holding encrypted secrets, jobs and the audit log;
  - `valet-keys`: the master key;
  - `valet-session`: `dev`'s session.
- **Back up the master key** if you store secrets you care about. Without it, stored secrets can't be decrypted:

  ```sh
  docker run --rm -v <project>_valet-keys:/k alpine cat /k/master.key
  ```

  `docker volume ls` shows the project's volume names.
- **Only the hosts in `valet/valet.yaml` are reachable from `dev`.** Package installs and the model API work by default; add what else your project needs and restart.
- **Pin a Valet image** with `VALET_IMAGE` in the environment you launch from. The default is `ghcr.io/xcwds/valet:dev`.

## Trade-offs

- **VS Code's server and extensions.** `dev` can't download them itself, so VS Code installs them from your machine. Extensions that call out at run time only reach the allowed hosts.
- **The model API credential stays in the container.** Claude Code's own login stays in `dev` (Valet's RFC decision 12), so give agents an API key you can revoke.
