;;;; clog-inspector.lisp
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-inspector)

;;
;; A length-limited print representation of an object,
;; shown as a headline on top of an inspector.
;;

(defun print-string-with-class-prefix (object max-length)
  (->> (write-to-string object :escape t :length max-length)
       (str:concat (str:downcase (class-name (class-of object))) " ")
       (str:shorten max-length)))

;;
;; Construct the HTML/DOM representation of the inspector
;;

(defun children (element)
  (loop for child = (clog:first-child element) then (clog:next-sibling child)
        until (equal (clog:html-id child) "undefined")
        collect child))

(defun activate-tab (tabs active-id)
  (dolist (child (children tabs))
    (if (string= (clog:html-id child) active-id)
        (clog:add-class child "active")
        (clog:remove-class child "active"))))

(defun activate-view (pane ids active-id)
  (dolist (id ids)
    (setf (clog:hiddenp (clog:attach-as-child pane id)) t))
  (setf (clog:hiddenp (clog:attach-as-child pane active-id)) nil))

(defun create-title-bar (pane object)
  (clog:create-div pane :class "inspector-title-bar"
                        :content (print-string-with-class-prefix object 40)))

(defun create-inspector-tabs (pane views ids)
  (let ((view-titles (mapcar #'views:title views))
        (tabs (clog:create-div pane :class "inspector-tabs")))
    (loop for tab-text in view-titles
          for id in ids
          do (let ((id-in-closure id)
                   (tab (clog:create-button tabs
                                            :content tab-text
                                            :html-id (gensym "tab"))))
               (clog:set-on-click tab #'(lambda (obj)
                                          (declare (ignore obj))
                                          (activate-tab tabs (clog:html-id tab))
                                          (activate-view pane ids id-in-closure)))))
    (activate-tab tabs (clog:html-id (first (children tabs))))
    (activate-view pane ids (first ids))))

(defun create-inspector-body (pane views ids)
  (let* ((body (clog:create-div pane :class "inspector-body")))
    (loop for view in views
          for id in ids
          do (let ((view-element (clog:create-div body :html-id id)))
               (setf (clog:inner-html view-element) (views:html view))
               (setf (clog:hiddenp view-element) (not (equal id (first ids))))))))

(defun create-inspector-pane (body object)
  (let* ((views (views:all-views object))
         (sorted-views (sort (copy-list views) #'< :key #'views:priority))
         (ids (mapcar #'(lambda (x) (declare (ignore x)) (gensym "view"))
                      sorted-views))
         (pane (clog:create-div body :class "inspector-pane")))
    (create-title-bar pane object)
    (create-inspector-tabs pane sorted-views ids)
    (create-inspector-body pane sorted-views ids)))

(defparameter *css*
"
.inspector-pane {
  width: 500px;
  height: 700px;
  margin: 10px;
  border: 1px solid #ccc;
  box-sizing:border-box;
}
.inspector-title-bar {
  background-color: #ccc;
  padding: 5px 6px;
}
.inspector-tabs {
  overflow: hidden;
  border: 1px solid #ccc;
  background-color: #f1f1f1;
}
.inspector-tabs button {
  background-color: inherit;
  float: left;
  border: none;
  outline: none;
  cursor: pointer;
  padding: 5px 6px;
}
.inspector-tabs button:hover {
  background-color: #ddd;
}
.inspector-tabs button.active {
  background-color: #ccc;
}
.inspector-body {
  overflow: auto;
  padding: 5px;
}
")

;;
;; Open an inpector in a new browser tab or window.
;; This is done by assigning the object to *object* and then
;; opening the inspector URL in a browser. The browser connecting
;; to the Lisp process causes on-new-window to be called, which
;; reads *object*. This should be OK for the typical interactive
;; use case, but if you call clog-inspect in a loop, you will probably
;; get a mess.
;;

(defvar *object* nil)

(defun on-new-window (body)
  (let ((sb (clog:create-style-block body)))
    (setf (clog:text sb) *css*))
  (let ((html-document (clog:html-document body)))
    (setf (clog:title html-document) "Inspector"))
  (create-inspector-pane body *object*))

(defun clog-inspect (object)
  (setf *object* object)
  (clog:open-browser
   :url (format nil "http://127.0.0.1:~A/inspector" clog:*clog-port*)))

;;
;; Initialization
;;
(clog:initialize nil)
(clog:set-on-new-window #'on-new-window
                        :path "/inspector")
