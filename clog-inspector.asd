;;;; System definition
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(asdf:defsystem #:clog-inspector
  :description "A moldable object inspector based on CLOG"
  :author "Konrad Hinsen <konrad.hinsen@fastmail.net>"
  :license  "GPL"
  :version "0.0.1"
  :serial t
  :depends-on (#:clog #:clog-ace
               #:html-inspector-views
               #:html-inspector-views/standard
               #:arrows
               #:str)
  :components ((:file "package")
               (:file "clog-inspector")
               (:file "clog-inspector-views")
               (:file "playground")))
