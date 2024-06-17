;;;; Built-in tutorial
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-moldable-inspector)

;;
;; Tutorial infrastructure
;;

(defclass tutorial (hv:gui-class) ())

(defvar *tutorial* (make-instance 'tutorial :pane-title "Tutorial"))

(defun tutorial ()
 (clog-inspect :object *tutorial*))

;;
;; Views
;;

(hv:defview overview (object tutorial)
  (hv:lazy-html-view :title "Overview" :priority 1
    (hv:html
      (:h4 (hv:esc "What is a moldable inspector?"))
      (:p (hv:esc "As a Common Lisp user, you have probably seen an inspector
before. But what makes an inspector ") (:i (hv:esc "moldable")) (hv:esc "?"))
      (:p (:a :href "https://moldabledevelopment.com/" "Moldable development")
          (hv:esc " is about development tools being customizable to fit the
 needs of a specific situation, or even a specific problem being investigated.
This requires customization to be cheap, to the point that it becomes feasible
to write single-use tools. You can think of a Unix shell as an early moldable
tool, since it can be customized by writing shell scripts."))
      (:p (hv:esc "This inspector is customizable by adding or overriding ")
          (:i (hv:esc "views")) (hv:esc " for specific classes or objects.
In an inspector pane, such as the one you are looking at, each view occupies
one tab. By clicking on a tab, you switch to a different view."))
      (:p (hv:esc "A view consists of HTML code with embedded references
(to other objects) and action buttons. For the details, see \"Defining views\""))
      (:h4 (hv:esc "Basic usage"))
      (:p (hv:esc "To open an inspector, use the function ")
          (:ul (:li (hv:object-ref #'clog-inspect :highlight t)))
          (hv:esc "Click on the function name to see the function!"))
      (:p (hv:esc "If you use the inspector often, it is worth defining a shortcut in your default workspace package. Here is mine:")
          (:pre (:code "
(defun inspect (object)
  (clog-moldable-inspector:clog-inspect :object object))")))
      (:p (hv:esc "There are a few convenience functions as well (again, click on the function names):"))
      (:ul (:li (hv:object-ref #'clog-inspect-package :highlight t))
           (:li (hv:object-ref #'clog-inspect-system :highlight t))
           (:li (hv:object-ref #'clog-inspect-class :highlight t))))))
