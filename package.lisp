;;;; Package definition
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(defpackage :clog-inspector
  (:use :cl)
  (:local-nicknames (:hv :html-inspector-views) (:hvs :html-inspector-views/standard))
  (:import-from :arrows
   :-> :-<> :->> :-<>> :some-> :some->>)
  (:export :clog-inspect
           :clog-inspect-package
           :clog-inspect-system
           :clog-inspect-class))
