;;;; Package definition
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(defpackage :clog-inspector
  (:use :cl)
  (:local-nicknames (:views :html-inspector-views))
  (:export :clog-inspect))
