;;;; Views for the CLOG inspector
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-moldable-inspector)

;;
;; CLOG view class
;;

(defclass clog-view (hv:view)
  ((create-fn :reader create-fn :initarg :create-fn)))

(defmethod hv:view-references ((view clog-view))
  nil)

;;
;; Create a view element in the DOM
;;

(defgeneric create-view-element (pane parent-element view))

(defmethod create-view-element (pane parent-element (view clog-view))
  (funcall (create-fn view) pane parent-element))

(defmethod create-view-element (pane parent-element (view hv:html-view))
  (clog:js-execute parent-element
                   (format nil
                           "window.currentInspectorView = document.getElementById(\"~a\");"
                           (clog:html-id parent-element)))
  (dolist (asset (reverse (hv:view-assets view)))
    (case (car asset)
      (:js (clog:load-script
            (clog:html-document (clog:connection-body parent-element))
            (cdr asset)
            :load-only-once t))
      (:css (clog:load-css
             (clog:html-document (clog:connection-body parent-element))
             (cdr asset)
             :load-only-once t))))
  (setf (clog:inner-html parent-element) (hv:view-html view))
  (dolist (asset (hv:view-assets view))
    (when (eq (car asset) :script)
      (blocking-js-execute parent-element (cdr asset))))
  (set-object-references pane parent-element (hv:view-references view)))

(defun blocking-js-execute (clog-obj js-code &key (wait-timeout 3))
  (let* ((sem (bordeaux-threads:make-semaphore))
         (document (clog:html-document (clog:connection-body clog-obj)))
         (token (symbol-name (gensym)))
         (code-with-trigger
           (format nil "~A;$(clog['document']).trigger('on-load-script','~A')"
                   js-code token)))
    (flet ((on-load (obj received-token)
             (declare (ignore obj))
             (when (equalp token received-token)
               (bordeaux-threads:signal-semaphore sem))))
      (clog:set-on-load-script document #'on-load :one-time t)
      (clog:js-execute clog-obj code-with-trigger)
      (clog:flush-connection-cache clog-obj)
      (bordeaux-threads:wait-on-semaphore sem :timeout wait-timeout)))
  ;; It's not as blocking as it should be. As a workaround, wait
  ;; for a second before continuing.
  (sleep 1))

;;
;; File content view for text files
;;

(defmethod text-view (pathname ace-mode)
  (make-instance 'clog-view
                 :title "Text"
                 :priority 1
                 :create-fn #'(lambda (pane parent-element)
                                (declare (ignore pane))
                                (ace-view parent-element pathname ace-mode))))

(defun ace-view (parent-element pathname ace-mode)
  (let ((ace-element (clog-ace:create-clog-ace-element parent-element)))
    (clog:set-geometry ace-element
                       :width (- (clog:client-width parent-element) 5)
                       :height (- (clog:client-height parent-element) 5))
    (clog-ace:resize ace-element)
    (setf (clog-ace:font-size ace-element) 14)
    (setf (clog-ace:text-value ace-element)
          (alexandria:read-file-into-string pathname))
    (setf (clog-ace:mode ace-element)
          (if ace-mode
              (str:concat "ace/mode/" ace-mode)
              (clog-ace:get-mode-from-extension ace-element pathname)))
    (setf (clog-ace:read-only-p ace-element) t)))

(defmethod hvs:file-content-view ((type (eql :lisp)) pathname)
  (text-view pathname "lisp"))

(defmethod hvs:file-content-view ((type (eql :asd)) pathname)
  (text-view pathname "lisp"))

(defmethod hvs:file-content-view ((type (eql :md)) pathname)
  (text-view pathname "markdown"))

(defmethod hvs:file-content-view ((type (eql :txt)) pathname)
  (text-view pathname "text"))

(defmethod hvs:file-content-view ((type (eql :html)) pathname)
  (text-view pathname "html"))

(defmethod hvs:file-content-view ((type (eql :js)) pathname)
  (text-view pathname "javascript"))

(defmethod hvs:file-content-view ((type (eql :css)) pathname)
  (text-view pathname "css"))

(defmethod hvs:file-content-view ((type (eql :txt)) pathname)
  (text-view pathname "text"))

(defmethod hvs:file-content-view ((type (eql :texi)) pathname)
  (text-view pathname "text"))

;;
;; Source code view in ACE
;;

;; Redefine methods from html-inspector-views
(hv:defview hvs:👀source (object function)
  (multiple-value-bind (pathname offset)
      (hvs::source-code-location object)
    (when (and pathname offset)
      (make-instance 'clog-view
                     :title "Source code"
                     :priority 1
                     :create-fn #'(lambda (pane parent-element)
                                    (declare (ignore pane))
                                    (ace-source-view parent-element pathname offset))))))

(hv:defview hvs:👀source (object class)
  (multiple-value-bind (pathname offset)
      (hvs::source-code-location object)
    (when (and pathname offset)
      (make-instance 'clog-view
                     :title "Source code"
                     :priority 1
                     :create-fn #'(lambda (pane parent-element)
                                    (declare (ignore pane))
                                    (ace-source-view parent-element pathname offset))))))

(hv:defview hvs:👀source (object method)
  (multiple-value-bind (pathname offset)
      (hvs::source-code-location object)
    (when (and pathname offset)
      (make-instance 'clog-view
                     :title "Source code"
                     :priority 1
                     :create-fn #'(lambda (pane parent-element)
                                    (declare (ignore pane))
                                    (ace-source-view parent-element pathname offset))))))

(hv:defview hvs:👀source (object package)
  (multiple-value-bind (pathname offset)
      (hvs::source-code-location object)
    (when (and pathname offset)
      (make-instance 'clog-view
                     :title "Source code"
                     :priority 8
                     :create-fn #'(lambda (pane parent-element)
                                    (declare (ignore pane))
                                    (ace-source-view parent-element pathname offset))))))

(defun ace-source-view (parent-element pathname offset)
  (let ((ace-element (clog-ace:create-clog-ace-element parent-element)))
    (clog:set-geometry ace-element
                       :width (- (clog:client-width parent-element) 5)
                       :height (- (clog:client-height parent-element) 5))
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
      (loop for i from 1 to character-offset
            count (eql #\Newline (read-char input nil nil))))))

;;
;; Views on the clog-obj hierarchy
;;

(defmethod hv:text-representation ((element clog:clog-element))
  (format nil "~a id=~a"
          (-> element clog:html-tag str:downcase)
          (clog:html-id element)))

(hv:defview 👀tree (element clog:clog-element)
  (hv:lazy-html-view :title "Tree" :priority 1
    (hv:html
      (when-let (body (clog:connection-body element))
        (when-let (document (clog:html-document body))
          (cl-who:htm
           (:h4 "Document")
           (hv:object-ref document)))
        (cl-who:htm
         (:h4 "Body")
         (hv:object-ref body)))
      (when-let (parent (clog:parent element))
        (cl-who:htm
         (:h4 "Parent")
         (hv:object-ref parent)))
      (let ((first (clog:first-child element)))
        (unless (or (string= (clog:html-id first) "undefined")
                    (string= (clog:html-tag first) "undefined"))
          (cl-who:htm
           (:h4 "Children")
           (hv:html-table (child-elements element))))))))

(hv:defview 👀html (element clog:clog-element)
    (hv:html-code-view (hv:thunk (or (clog:outer-html element) ""))
                       :title "HTML" :priority 5))

;;
;; An attempt to see the JavaScript object "clog". Commented out
;; because it easily fills the heap on the Lisp side.
;;

;; (hv:defview 👀clog-objects (document clog:clog-document)
;;   (when-let (ids (-<> document
;;                    (clog:js-query "Object.getOwnPropertyNames(clog)")
;;                    (str:split "," <>)
;;                    (sort #'string<)))
;;     (hv:lazy-html-view :title "Clog objects" :priority 5
;;       (hv:html
;;         (:table :class "inspector-table"
;;                 (loop for id in ids do
;;                   (hv:html
;;                     (:tr (:td (hv:eval-button
;;                                id
;;                                (hv:thunk
;;                                 (clog::make-clog-element (clog::connection-id document) id))))))))))))
