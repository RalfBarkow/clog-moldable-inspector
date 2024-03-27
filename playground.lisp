;;;; Playground view for the CLOG inspector
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-inspector)

;;
;; Playground view
;;

(hv:defview playground (object t)
  (make-instance 'clog-view
                 :title "Playground"
                 :priority 100
                 :create-fn #'(lambda (parent)
                                (playground-view parent object))))

(defun playground-view (parent object)
  (let* ((view (clog:create-div parent :class "inspector-playground"))
         (ace (clog-ace:create-clog-ace-element view))
         (eval-button (clog:create-button view :content "Eval")))
    (setf (clog-ace:mode ace) "ace/mode/lisp")
    (setf (clog-ace:font-size ace) 14)
    (clog:js-execute ace
                     (format nil "~A.setOption('minLines', 1)"
                             (clog-ace::js-ace ace)))
    (clog:js-execute ace
                     (format nil "~A.setOption('maxLines', Infinity)"
                             (clog-ace::js-ace ace)))
    (clog:set-geometry ace :width (- (clog:client-width parent) 5))
    (clog-ace:resize ace)
    (clog-ace:focus ace)
    (clog:set-on-mouse-click
     eval-button
     #'(lambda (obj event)
         (declare (ignore obj))
         (let* ((current-pane (-> parent
                                  clog:parent-element
                                  clog:parent-element))
                (parent-of-current-pane (-> current-pane clog:parent-element)))
           (unless (getf event :shift-key)
             (dolist (pane (following-siblings current-pane))
               (clog:destroy pane)))
           (create-inspector-pane parent-of-current-pane 
                                  (-> (clog-ace:text-value ace)
                                      (eval-in-context object))))))))

;; Suppress the view for GUI classes
(defmethod playground ((object hv:gui-class))
  nil)

;;
;; Eval a string in the context of an object
;;
(defvar *current-object*)

(defun eval-in-context (string object)
  (let* ((names (hvs:slot-names object))
         (local-names (mapcar #'(lambda (symbol)
                                  (list (-> symbol symbol-name intern) symbol))
                              names))
         (*current-object* object))
    (-> (list 'with-slots local-names '*current-object*
              (with-input-from-string (input string)
                (read input)))
        eval)))
