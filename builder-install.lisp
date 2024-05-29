(in-package :clog-moldable-inspector)

;; CL-USER> (ql:quickload :clog-moldable-inspector/tools)
;; To load "clog-moldable-inspector/tools":
;;     clog-moldable-inspector/tools
;; ; Loading "clog-moldable-inspector/tools"
;; ..................................................
;; [package clog-moldable-inspector]....
;; (:CLOG-MOLDABLE-INSPECTOR/TOOLS)
;; CL-USER> (clog-tools:clog-builder)

(clog-tools:add-inspector "Moldable Inspector"
                          (lambda (symbol title value clog-obj)
                            (clog-inspect :object symbol :clog-obj clog-obj)))