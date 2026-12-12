;;;; Views for the CLOG inspector
;;
;;;; Copyright (c) 2024-2025 Konrad Hinsen <konrad.hinsen@fastmail.net>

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
  (when-let (body (clog:connection-body parent-element))
    ;; If body is nil, the connection has already been closed.
    (let (paths)
      (dolist (asset (reverse (hv:view-assets view)))
        (case (first asset)
          (:path (clog-connection:add-plugin-path
                  (str:concat "^" (second asset))
                  (third asset))
                 (pushnew (rest asset) paths
                          :test #'equal :key #'first))
          (:js (clog:load-script
                (clog:html-document body)
                (auto-version (rest asset) paths)
                :load-only-once t))
          (:css (clog:load-css
                 (clog:html-document body)
                 (auto-version (rest asset) paths)
                 :load-only-once t))))))
  (setf (clog:inner-html parent-element) (hv:view-html view))
  ;; Run scripts from the asset list
  (dolist (asset (hv:view-assets view))
    (when (eq (car asset) :script)
      (blocking-js-execute parent-element (cdr asset))))
  ;; Set event handlers for object references etc.
  (set-event-handlers pane parent-element (hv:view-references view))
  ;; Process transclusions and reactive elements
  (dolist (ref (hv:view-references view))
    (let* ((html-id (car ref))
           (html-id-parts (str:split "-" html-id))
           (ref-type (first html-id-parts))
           (target (cdr ref)))
      (cond
        ;; The target of a transclusion is a view, which is inserted
        ;; as a child of the div referred to by the html-id.
        ((string= ref-type "transclusion")
         (let ((parent-div (clog:attach-as-child parent-element html-id)))
           (assert (typep target 'hv:view))
           (create-view-element pane parent-div target)))
        ;; The target of an input reference is a cell receiving the input value.
        ((string= ref-type "input")
         (assert (lwcells:cell-p target))
         (clog:set-on-input
          (clog:attach-as-child parent-element html-id)
         #'(lambda (obj)
             (declare (ignore obj))
             (setf (lwcells:cell-ref target)
                   (get-input parent-element html-id)))))
        ;; The target of a change reference is a cell receiving the input value.
        ((string= ref-type "change")
         (assert (lwcells:cell-p target))
         (clog:set-on-change
          (clog:attach-as-child parent-element html-id)
         #'(lambda (obj)
             (declare (ignore obj))
             (setf (lwcells:cell-ref target)
                   (get-input parent-element html-id)))))
        ((string= ref-type "subview")
         (let ((parent-div (clog:attach-as-child parent-element html-id)))
           (assert (typep target 'hvr:subview))
           (flet ((update (cell)
                    (declare (ignore cell))
                    (let ((subview (-> target
                                     hvr:subview-thunk
                                     hv:eval-thunk)))
                      (when subview
                        (create-view-element pane parent-div subview)))))
             (dolist (cell (hvr:subview-dependencies target))
               (lwcells:add-observer cell #'update))
             (update nil))))))))

(defun auto-version (asset-url paths)
  (or (dolist (path paths)
        (let ((url-prefix (first path))
              (directory (second path)))
          (when (str:starts-with? url-prefix asset-url)
            (let* ((rest-url (str:substring (length url-prefix) nil asset-url))
                   (file (merge-pathnames rest-url (str:concat directory "/")))
                   (date (and (uiop:file-exists-p file)
                              (file-write-date file))))
              (return (format nil "~A?date=~A" asset-url date))))))
      asset-url))

(defun get-input (clog-obj html-id)
  (let* ((element (clog:attach-as-child clog-obj html-id
                                        :clog-type 'clog:clog-form-element))
         (type (clog:attribute element "type")))
    (cond
      ((or (string= type "checkbox")
           (string= type "radio"))
       (if (string= "true" (clog:property element "checked"))
           (clog:value element)
           nil))
      (t (clog:value element)))))

(defun blocking-js-execute (clog-obj js-code &key (wait-timeout 3))
  (when-let (body (clog:connection-body clog-obj))
    (let* ((sem (bordeaux-threads:make-semaphore))
           (document (clog:html-document body))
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
    (sleep 1)))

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
    ;; Ace's renderer already observes its container for size changes.
    (clog:set-styles ace-element '(("width" "100%")
                                   ("height" "100%")
                                   ("box-sizing" "border-box")))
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

(defmethod hvs:file-content-view ((type (eql :org)) pathname)
  (text-view pathname "text"))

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

(defmethod hvs:file-content-view ((type (eql :tex)) pathname)
  (text-view pathname "tex"))

(defmethod hvs:file-content-view ((type (eql :texi)) pathname)
  (text-view pathname "text"))

(defmethod hvs:file-content-view ((type (eql :scr)) pathname)
  (text-view pathname "text"))

(defmethod hvs:file-content-view ((type (eql :csv)) pathname)
  (text-view pathname "text"))

;; Action buttons for loading JS and CSS files

(defmethod hvs:file-content-action-buttons ((type (eql :js)) pathname)
  (hv:action-button "Load"
                    (hv:thunk (clog:load-script
                               nil ;; (clog:html-document body)
                               pathname))
                    "Load JS code into browser"))

(defmethod hvs:file-content-action-buttons ((type (eql :css)) pathname)
  (hv:action-button "Load"
                    (hv:thunk (clog:load-css
                               nil ;; (clog:html-document body)
                               pathname))
                    "Load CSS file into browser"))

;;
;; Views on the clog-obj hierarchy
;;

(defmethod hv:text-representation ((element clog:clog-element))
  (format nil "~a id=~a"
          (-> element clog:html-tag str:downcase)
          (clog:html-id element)))

(hv:defview 👀tree (element clog:clog-element)
  (hv:html-view :title "Tree" :priority 1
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
;;     (hv:html-view :title "Clog objects" :priority 5
;;       (hv:html
;;         (:table :class "inspector-table"
;;                 (loop for id in ids do
;;                   (hv:html
;;                     (:tr (:td (hv:eval-button
;;                                id
;;                                (hv:thunk
;;                                 (clog::make-clog-element (clog::connection-id document) id))))))))))))
