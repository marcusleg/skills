# marcusleg skills

Claude Code skills that take issues from a forge's tracker to merged pull requests, with agents running in herdr.

## Language

**Forge**:
The service that hosts a repository's code, its issues and its **pull requests**: GitHub, GitLab, or Forgejo/Gitea (one forge, sharing an API and the `tea` CLI).
_Avoid_: git host, code host, platform

**Pull request**:
A proposed change on a **forge**, reviewed and merged from a branch. GitLab's merge request is a pull request.
_Avoid_: merge request, MR, PR (in prose)

**Blocker**:
An open issue that must close before another issue can be started, whether the **forge** links the two natively or the blocked issue names it in a `Blocked by:` line.
_Avoid_: dependency, prerequisite
