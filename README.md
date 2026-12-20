# dev

scripts, references, and notes for all my dev stuff

**format:**
```
$ curl -fsSL https://raw.xcwds.com/<REPO>/<BRANCH>/<FILEPATH> | sh
```

**run docker install script**
```
$ curl -fsSL https://raw.xcwds.com/dev/main/install/docker.sh | sh
```

**devcontainer with a Valet sidecar**

[`.devcontainer/`](.devcontainer/README.md): a container for you and your agents with no route out and no GitHub credential; git, MCP and HTTPS go through a [Valet](https://github.com/xcwds/valet) sidecar. Copy it into any project.

