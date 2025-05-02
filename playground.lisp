;;;; Playground view for the CLOG inspector
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-moldable-inspector)

;;
;; Eval code in a playground
;;

;; TODO:
;;  - Search backwards from the cursor position for an in-package form.
;;  - Find top-level form near the cursor if selection is empty
;;  - Check selection for valid syntax if non-empty

(defun eval-playground-code (object string selection r1 c1 r2 c2)
  (format t "R: ~a C: ~a --> R: ~a C: ~a~%" r1 c1 r2 c2)
  (eval-in-context (if (zerop (length selection))
                       string
                       selection)
                   object))

(defun eval-in-context (string object)
  (format t "Evaluating: ~%~a~%" string)
  (let* ((names (hvs:slot-names object))
         (local-names (mapcar #'(lambda (symbol)
                                  (list (-> symbol symbol-name intern) symbol))
                              names)))
    (eval `(let ((,(intern "*" *package*) ,object))
             (with-slots ,local-names ,object
               ,(with-input-from-string (input string)
                  (read input)))))))

;;
;; Playground view
;;

(hv:defview 👀playground (object t)
  (make-instance 'clog-view
                 :title (hvs:dimmed "Playground")
                 :priority 100
                 :create-fn #'(lambda (pane parent-element)
                                (create-playground-view pane parent-element))))

;; Suppress the view for GUI classes
(hv:defview 👀playground (object hv:gui-class)
  nil)

(defun create-playground-view (pane parent-element)
  (let ((ace (clog-ace:create-clog-ace-element parent-element))
        (eval-button (clog:create-button parent-element :content "Eval")))
    (clog:set-geometry ace
                       :width (- (clog:client-width parent-element) 5)
                       :height (- (clog:client-height parent-element) 5))
    (clog-ace:resize ace)
    (setf (clog-ace:font-size ace) 14)
    (setf (clog-ace:text-value ace)
          (hvs:get-playground-content (pane-object pane)))
    (setf (clog-ace:mode ace) "ace/mode/lisp")
    (clog:set-on-mouse-click
     eval-button
     #'(lambda (obj event)
         (declare (ignore obj))
         (multiple-value-bind (r1 c1 r2 c2)
             (ace-get-range ace)
           (let ((text (clog-ace:text-value ace))
                 (selection (clog-ace:selected-text ace)))
             (with-slots (inspector object) pane
               (unless (getf event :shift-key)
                 (close-panes-after inspector pane))
               (create-pane inspector (eval-playground-code
                                           object text selection r1 c1 r2 c2)))))))
    (setf (clog:hiddenp eval-button) t)
    (clog:js-execute ace
                     (format nil
                             "~A.commands.addCommand(
                                   {name: \"evalLisp\",
                                    bindKey: \"Shift-Enter\",
                                    exec: function(editor) {
                                       clog['~A'].click();}});"
                             (clog-ace::js-ace ace)
                             (clog:html-id eval-button)))
    (clog:set-on-change
     ace
     #'(lambda (obj)
         (declare (ignore obj))
         (hvs:store-playground-content (pane-object pane) (clog-ace:text-value ace))))))

(defun ace-get-range (ace)
  (let* ((ace-ref (clog-ace::js-ace ace))
         (start-row (clog:js-query ace (format nil "~A.selection.getRange().start.row" ace-ref)))
        (start-column (clog:js-query ace (format nil "~A.selection.getRange().start.column" ace-ref)))
        (end-row (clog:js-query ace (format nil "~A.selection.getRange().end.row" ace-ref)))
        (end-column (clog:js-query ace (format nil "~A.selection.getRange().end.column" ace-ref))))
    (values
     (clog:js-to-integer start-row) (clog:js-to-integer start-column)
     (clog:js-to-integer end-row) (clog:js-to-integer end-column))))
