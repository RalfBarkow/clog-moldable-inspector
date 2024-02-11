;;;; clog-inspector.lisp
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-inspector)

(defvar *object* nil)

(defun on-new-window (body)
  (let* ((view (first (views:all-views *object*)))
         (html-document (clog:html-document body))
         (view-div (clog:create-div body)))
    (setf (clog:title html-document) (views:title view))
    (setf (clog:inner-html view-div) (views:html view))))

(defun clog-inspect (object)
  (setf *object* object)
  (clog:open-browser :url (format nil "http://127.0.0.1:~A/inspector" clog:*clog-port*)))

;;
;; Initialization
;;
(clog:initialize nil)
(clog:set-on-new-window #'on-new-window
                        :path "/inspector")
