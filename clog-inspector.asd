;;;; System definition
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(asdf:defsystem #:clog-inspector
  :description "Describe clog-inspector here"
  :author "Konrad Hinsen <konrad.hinsen@fastmail.net>"
  :license  "GPL"
  :version "0.0.1"
  :serial t
  :depends-on (#:clog #:clog-ace
               #:html-inspector-views
               #:arrows
               #:str)
  :components ((:file "package")
               (:file "clog-inspector")
               (:file "clog-inspector-views")))
