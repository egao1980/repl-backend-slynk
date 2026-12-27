(defsystem "repl-backend-slynk"
  :version "0.5.0"
  :description "Sly Slynk wire backend for repl-protocol"
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ((:version "repl-protocol" "0.18.0") "repl-protocol/swank-family")
  ;; Spawned images load slynk (ghcr.io/egao1980/cl-systems/slynk) with ASDF;
  ;; the server image never loads it, so it is an install root, not a dependency.
  :properties (:cl-repo (:ci (:with ("slynk"))))
  :serial t
  :pathname "src"
  :components ((:file "package")
               (:file "backend"))
  :in-order-to ((test-op (test-op "repl-backend-slynk/tests"))))

(defsystem "repl-backend-slynk/tests"
  :depends-on ("repl-backend-slynk" "repl-protocol/conformance" "process-backend-uiop" (:version "rove" "0.15.1") (:version "rove-fixtures" "0.1.2"))
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "backend-test"))
  :perform (test-op (o c)
                    (unless (symbol-call :rove :run c)
                      (error "tests failed for ~A" (component-name c)))))
