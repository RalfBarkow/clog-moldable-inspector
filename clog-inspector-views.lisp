;;;; Views for the CLOG inspector
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-inspector)

;;
;; CLOG view class
;;

(defclass clog-view (hv:view)
  ((create-fn :reader create-fn :initarg :create-fn)))

;;
;; Create a view element in the DOM
;;

(defgeneric create-view-element (parent view))

(defmethod create-view-element (parent (view clog-view))
  (funcall (create-fn view) parent))

(defmethod create-view-element (parent (view hv:html-view))
  (setf (clog:inner-html parent) (hv:html view))
  (set-object-references parent (hv:references view)))

(defmethod create-view-element (parent (view hv:lazy-html-view))
  (multiple-value-bind (html references)
      (funcall (hv:create-html view))
    (setf (clog:inner-html parent) html)
    (set-object-references parent references)))

;;
;; File content view for text files
;;

(defmethod text-view (pathname ace-mode)
  (make-instance 'clog-view
                 :title "Text"
                 :priority 1
                 :create-fn #'(lambda (parent)
                                (ace-view parent pathname ace-mode))))

(defun ace-view (parent pathname ace-mode)
  (let ((ace-element (clog-ace:create-clog-ace-element parent)))
    (clog:set-geometry ace-element
                       :width (- (clog:client-width parent) 5)
                       :height (- (clog:client-height parent) 5))
    (clog-ace:resize ace-element)
    (setf (clog-ace:font-size ace-element) 14)
    (setf (clog-ace:text-value ace-element)
          (alexandria:read-file-into-string pathname))
    (setf (clog-ace:mode ace-element) (str:concat "ace/mode/" ace-mode))
    (setf (clog-ace:read-only-p ace-element) t)))

(defmethod hvs:file-content ((type (eql :lisp)) pathname)
  (text-view pathname "lisp"))

(defmethod hvs:file-content ((type (eql :asd)) pathname)
  (text-view pathname "lisp"))

(defmethod hvs:file-content ((type (eql :md)) pathname)
  (text-view pathname "markdown"))

;;
;; Source code view in ACE
;;

;; Redefine the method from html-inspector-views
(hv:defview hvs:source (object function)
  (multiple-value-bind (pathname offset)
      (hvs::source-code-location object)
    (when (and pathname offset)
      (make-instance 'clog-view
                     :title "Source code"
                     :priority 1
                     :create-fn #'(lambda (parent)
                                    (ace-source-view parent pathname offset))))))

(defun ace-source-view (parent pathname offset)
  (let ((ace-element (clog-ace:create-clog-ace-element parent)))
    (clog:set-geometry ace-element
                       :width (- (clog:client-width parent) 5)
                       :height (- (clog:client-height parent) 5))
    (clog-ace:resize ace-element)
    (setf (clog-ace:font-size ace-element) 14)
    (setf (clog-ace:text-value ace-element)
          (alexandria:read-file-into-string pathname))
    (setf (clog-ace:mode ace-element) "ace/mode/lisp")
    (setf (clog-ace:read-only-p ace-element) t)
    (clog-ace:move-cursor ace-element (line-offset pathname offset) 0)
    (clog:js-execute ace-element
                     (format nil "~A.renderer.scrollCursorIntoView(~A.selection.getCursor(), ~A)"
                             (clog-ace::js-ace ace-element)
                             (clog-ace::js-ace ace-element)
                             0.8))
    (clog-ace:focus ace-element)))

(defun line-offset (pathname character-offset)
  (with-open-file (input pathname
                         :direction :input
                         :if-does-not-exist nil)
    (when input
      (+ 2 (loop for i from 1 to character-offset
                 count (eql #\Newline (read-char input nil nil)))))))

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
