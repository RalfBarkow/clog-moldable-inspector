;;;; clog-inspector.lisp
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-inspector)

(defvar *inspector-running* nil)

(defvar *body* nil)

(defun initialize ()
  (unless (clog:is-running-p)
    (clog:initialize nil :boot-file "/debug.html"))
  (unless *inspector-running*
    (clog:set-on-new-window (lambda (body)
                              (clog-connection:debug-mode (clog::connection-id body))
                              (clog-web:clog-web-initialize body)
                              (clog-gui:clog-gui-initialize body)
                              (setf *body* body))
                            :path "/inspector")
    (setf *inspector-running* t)
    (clog:open-browser :url (format nil "http://127.0.0.1:~A/inspector" clog:*clog-port*))))

(defun clog-inspect (object)
  (initialize)
  (let ((view (first (views:all-views object)))
         (html-document (clog:html-document *body*)))
    (setf (clog:title html-document) (views:title view))
    (clog:put html-document (views:html view))))
