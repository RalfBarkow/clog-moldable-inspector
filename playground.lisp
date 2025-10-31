;;;; Playground view for the CLOG inspector
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-moldable-inspector)

;;
;; Playground view
;;

(hv:defview hv:👀playground (object t)
  (make-instance 'clog-view
                 :title (hvs:dimmed "Playground")
                 :priority 100
                 :create-fn #'(lambda (pane parent-element)
                                (create-playground-view pane parent-element))))

;; Suppress the view for GUI classes
(hv:defview hv:👀playground (object hv:gui-class)
  nil)

(defun create-playground-view (pane parent-element)
  (let* ((enabled? (inspector-playground? (inspector pane)))
         (warning (unless enabled?
                    (clog:create-div parent-element :class "inspector-error"
                                     :content "Playground evaluation disabled for security reasons. You must install the software on your own computer to run code in the playground.")))
         (ace (clog-ace:create-clog-ace-element parent-element))
         (tool-bar (clog:create-div parent-element))
         (eval-button (clog:create-button tool-bar
                                          :style "border-style:solid; border-width: 2px; margin: 2px; padding: 2px; display:block; margin-left:auto; margin-right:0"
                                          :content "Eval")))
    (clog:set-geometry ace
                       :width (- (clog:client-width parent-element) 2)
                       :height (- (clog:client-height parent-element)
                                  (clog:client-height tool-bar)
                                  (if warning
                                      (clog:client-height warning)
                                      0)))
    (clog-ace:resize ace)
    (setf (clog-ace:font-size ace) 14)
    (setf (clog-ace:text-value ace)
          (hvs:get-playground-content (pane-object pane)))
    (setf (clog-ace:mode ace) "ace/mode/lisp")
    (unless enabled?
      (setf (clog:attribute eval-button "disabled") t))
    (when enabled?
      (clog:set-on-mouse-click
       eval-button
       #'(lambda (obj event)
           (declare (ignore obj))
           (multiple-value-bind (r1 c1 r2 c2)
               (ace-get-range ace)
             (let* ((text (clog-ace:text-value ace))
                    (lines (str:lines text))
                    (pos1 (+ c1 1 (length (str:unlines (subseq lines 0 r1)))))
                    (pos2 (+ c2 1 (length (str:unlines (subseq lines 0 r2))))))
               (with-slots (inspector object) pane
                 (unless (getf event :shift-key)
                   (close-panes-after inspector pane))
                 (create-pane inspector (hvs:playground-eval object pos1 pos2)))))))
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
           (hvs:store-playground-content (pane-object pane) (clog-ace:text-value ace)))))))

(defun ace-get-range (ace)
  (let* ((ace-ref (clog-ace::js-ace ace))
         (start-row (clog:js-query ace (format nil "~A.selection.getRange().start.row" ace-ref)))
        (start-column (clog:js-query ace (format nil "~A.selection.getRange().start.column" ace-ref)))
        (end-row (clog:js-query ace (format nil "~A.selection.getRange().end.row" ace-ref)))
        (end-column (clog:js-query ace (format nil "~A.selection.getRange().end.column" ace-ref))))
    (values
     (clog:js-to-integer start-row) (clog:js-to-integer start-column)
     (clog:js-to-integer end-row) (clog:js-to-integer end-column))))
