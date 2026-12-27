(in-package #:repl-backend-slynk/tests)

(deftest rpc-table
  (let ((conn (make-instance 'slynk-connection :socket nil :stream nil)))
    (ok (equal (wire-symbol-name (repl-protocol:rpc-symbol conn :backtrace)) "BACKTRACE"))
    (ok (equal (wire-symbol-package (repl-protocol:rpc-symbol conn :backtrace)) "SLYNK"))
    (ok (signals (repl-protocol:rpc-symbol conn :no-such-op) 'repl-protocol-error))))

(deftest miser-floor
  ;; #9: on a Miser whose MISER-EXT lacks what Slynk's Miser backend uses (0.1.0),
  ;; the spawn stops with an error naming Miser 0.4.0, not a reader error.
  (let* ((form (repl-backend-slynk::miser-floor-form))
         (forms (repl-backend-slynk::slynk-loader-forms "/tmp/x.port")))
    (ok (< (position form forms :test #'equal)
           (position "(asdf:load-system :slynk)" forms :test #'equal))
        "checked before Slynk loads")
    (ok (null (eval (read-from-string form))) "this Lisp passes")
    (if (find-package "MISER-EXT")
        (skip "a real MISER-EXT is loaded")
        (let ((package (make-package "MISER-EXT" :use '())))
          (unwind-protect
               (progn
                 (export (intern "STRING-TO-OCTETS" package) package)
                 (let ((message (handler-case (progn (eval (read-from-string form)) nil)
                                  (error (e) (princ-to-string e)))))
                   (ok (and message (search "needs Miser 0.4.0 or later" message)) "names the Miser it needs")
                   (ok (and message (search "MISER-EXT:WHO-CALLS" message)) "names a missing symbol")
                   (ng (and message (search "MISER-EXT:STRING-TO-OCTETS" message)) "not an exported one")))
            (delete-package package))))))

(deftest slynk-conformance
  (process-backend-uiop:use-uiop-process-backend)
  (let* ((conn (repl-spawn (make-slynk-backend)))
         (log (connection-log-file conn)))
    (ok (probe-file log))
    (unwind-protect (repl-protocol/conformance:run-conformance conn)
      (repl-disconnect conn :kill t))
    (ok (not (probe-file log)) "the image's log is deleted with it")))

(defun abort-all (conn)
  (loop for state = (repl-debugger-state conn)
        while state
        do (handler-case
               (repl-invoke-restart conn (let ((r (find-if (lambda (r) (search "ABORT" (string (restart-info-name r)) :test #'char-equal))
                                                           (debugger-state-restarts state))))
                                           (if r (restart-info-index r) 0)))
             (repl-not-in-debugger () (return)))))

(deftest channel-input-after-abort
  ;; Slynk's ABORT sends the channel's prompt, then drops the events already
  ;; queued for the channel: input sent on that prompt must not be lost.
  (process-backend-uiop:use-uiop-process-backend)
  (let* ((conn (repl-spawn (make-slynk-backend)))
         (channel (progn
                    ;; widen the window: the thread is slow to start dropping
                    (repl-eval conn "(defmethod slynk::drop-unprocessed-events :around (c) (sleep 0.3) (call-next-method))")
                    (repl-open-channel conn)))
         (lost 0))
    (unwind-protect
         (dotimes (i 10)
           (ok (typep (repl-channel-eval channel "(error \"boom\")") 'debugger-state))
           (abort-all conn)
           (handler-case
               (unless (equal (eval-result-values (repl-channel-eval channel "(+ 1 1)" :timeout 5)) '("2"))
                 (incf lost))
             (repl-timeout () (incf lost))))
      (ignore-errors (repl-close-channel channel))
      (repl-disconnect conn :kill t))
    (ok (zerop lost) (format nil "~D of 10 evaluations after an abort were lost" lost))))
