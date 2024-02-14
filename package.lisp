;;;; Package definition
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(defpackage :clog-inspector
  (:use :cl)
  (:local-nicknames (:views :html-inspector-views))
  (:import-from :arrows
   :-> :-<> :->> :-<>> :some-> :some->>)
  (:export :clog-inspect))
