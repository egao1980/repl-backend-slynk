# repl-backend-slynk

Sly [Slynk](https://github.com/joaotavora/sly) wire backend for [`repl-protocol`](https://github.com/egao1980/repl-protocol).

```lisp
(asdf:load-system "repl-backend-slynk")
(stack-repl:repl-connect (repl-backend-slynk:make-slynk-backend) :port 4005)   ; attach
(stack-repl:repl-spawn (repl-backend-slynk:make-slynk-backend))                ; fresh image
```

`repl-spawn` loads Slynk and its `slynk/mrepl` contrib in a `ros +Q run` child (no Quicklisp) with `asdf:load-system`, from the directory this image finds Slynk in (`repl-protocol:system-registry-form`; install it with cl-repo: `ghcr.io/egao1980/cl-systems/slynk`, here an `:ci :with` root), and calls `slynk:start-server`. On Miser it needs Miser 0.4.0 or later: an older one (0.1.0) stops the spawn with an error naming the `MISER-EXT` symbols it lacks. The image, its connection and its log file are one thing (0.4.0, `spawn-connection`): when any step of the start fails nothing is left, and `repl-disconnect :kill t` deletes the log (`connection-log-file`). `repl-save-image` (0.5.0) writes a spawned SBCL or CCL image to a file and gives the command that starts it again.

Beyond the shared Swank-family surface, Slynk supports channels: `repl-open-channel` creates an mrepl (its own thread, package and `#v<entry>:<index>` history; its dedicated output socket is connected for you), `repl-channel-eval`, `repl-channel-inspect`, `repl-close-channel`. Stepping uses `sly-db-step` / `-next` / `-out`. Tests run the shared `repl-protocol/conformance` suite against a spawned SBCL.

## License

MIT
