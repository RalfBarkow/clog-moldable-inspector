;;;; Moldable inspector based on CLOG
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
;; Define the mouse click actions for the object references
;; embedded in a DOM element.
;;

(defun set-object-references (element references)
  (dolist (ref references)
    (let* ((target (cdr ref))
           (current-pane (-> element
                             clog:parent-element
                             clog:parent-element))
           (parent-of-current-pane (-> current-pane
                                       clog:parent-element))
           (ref-element (clog:attach-as-child element (car ref))))
      (clog:set-on-mouse-click ref-element
                               #'(lambda (obj event)
                                   (declare (ignore obj))
                                   (unless (getf event :shift-key)
                                     (dolist (pane (following-siblings current-pane))
                                       (clog:destroy pane)))
                                   (create-inspector-pane parent-of-current-pane target))))))


;;
;; Construct the HTML/DOM representation of the inspector
;;

(defun children (element)
  (loop for child = (clog:first-child element) then (clog:next-sibling child)
        until (equal (clog:html-id child) "undefined")
        collect child))

(defun following-siblings (element)
  (loop for sibling = (clog:next-sibling element) then (clog:next-sibling sibling)
        until (equal (clog:html-id sibling) "undefined")
        collect sibling))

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
  (let* ((bar (clog:create-div pane :class "inspector-title-bar"))
         (title (clog:create-span bar))
         (close (clog:create-button bar
                                    :class "inspector-close-button"
                                    :content "×")))
    (multiple-value-bind (html references)
        (hv:title-bar object)
      (setf (clog:inner-html title) html)
      (set-object-references title references))
    (setf (clog:width title) (- (clog:width bar) (clog:offset-width close)))
    (setf (clog:overflow-x title) :hidden)
    (clog:set-on-click close #'(lambda (obj)
                                 (declare (ignore obj))
                                 (clog:destroy pane)))
    bar))

(defun create-inspector-tabs (pane views ids)
  (let ((view-titles (mapcar #'hv:title views))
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
    (activate-view pane ids (first ids))
    tabs))

(defun create-inspector-body (pane height views ids)
  (let* ((body (clog:create-div pane :class "inspector-body")))
    (loop for view in views
          for id in ids
          do (let ((view-element (clog:create-div body
                                                  :html-id id
                                                  :class "inspector-view")))
               (setf (clog:hiddenp view-element) (not (equal id (first ids))))
               ;; The 10 pixels account for the padding for
               ;; inspector-view in the CSS. There doesn't seem
               ;; to be a way to retrieve this value via CLOG.
               (setf (clog:height view-element) (- height 10))
               (create-view-element view-element view)))))

(defun create-inspector-pane (parent object)
  (let* ((views (hv:all-views object))
         (sorted-views (sort (copy-list views) #'< :key #'hv:priority))
         (ids (mapcar #'(lambda (x) (declare (ignore x)) (gensym "view"))
                      sorted-views))
         (pane (clog:create-div parent :class "inspector-pane"))
         (title-bar (create-title-bar pane object))
         (tab-bar (create-inspector-tabs pane sorted-views ids))
         (height (- (clog:height pane)
                    (clog:offset-height title-bar)
                    (clog:offset-height tab-bar))))
    (create-inspector-body pane height sorted-views ids)
    (setf (clog:scroll-left parent)
          (- (clog:scroll-width parent) (clog:client-width parent)))))

(defparameter *css*
"
.inspector {
  display: flex;
  justify-content: start;
  height: 99vh;
  overflow: auto;
}
.inspector-error {
  color: red;
}
.inspector-index {
  color: #aaa;
  padding: 5px 0px;
}
.inspector-pane {
  flex-basis: 600px;
  min-width: 600px;
  height: 100%;
  margin: 0px 10px;
  border: 1px solid #ccc;
  box-sizing:border-box;
}
.inspector-title-bar {
  display: flex;
  flex-wrap: nowrap;
  justify-content: start;
  align-items: center;
  background-color: #ccc;
  padding: 5px 6px;
  white-space: nowrap;
}
.inspector-title-bar button {
  background-color: inherit;
  float: right;
  border: none;
  outline: none;
  cursor: pointer;
  padding: 0px 5px;
}
.inspector-title-bar-class {
  cursor: pointer;
  display: inline;
  padding: 0px 5px;
}
.inspector-title-bar-class:hover {
  background-color: #aaa;
}
.inspector-title-bar-object {
  cursor: pointer;
  display: inline;
  overflow: hidden;
  padding: 0px 5px;
}
.inspector-title-bar-object:hover {
  background-color: #aaa;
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
  padding: 5px;
}
.inspector-view {
  overflow: auto;
  white-space: nowrap;
}
.inspector-clickable {
  background-color: inherit;
  border: none;
  outline: none;
  cursor: pointer;
}
.inspector-clickable:hover {
  background-color: #ddd;
}
.inspector-text {
  text-wrap: wrap;
  word-wrap: normal;
  white-space: pre;
}
.inspector-tree li {
  display: block;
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
  (let ((inspector (clog:create-div body :class "inspector")))
    (create-inspector-pane inspector *object*)))

(defun clog-inspect ( &optional (object hvs:*image*))
  (setf *object* object)
  (clog:open-browser
   :url (format nil "http://127.0.0.1:~A/inspector" clog:*clog-port*)))

;; Shorthands for convenience

(defun clog-inspect-package (&optional string-or-symbol)
  (if string-or-symbol
      (clog-inspect (find-package string-or-symbol))
      (clog-inspect *package*)))

(defun clog-inspect-system (string-or-symbol)
  (clog-inspect (asdf:find-system string-or-symbol)))

(defun clog-inspect-class (string-or-symbol)
  (clog-inspect (find-class string-or-symbol)))

;;
;; Initialization
;;
(clog:initialize nil)
(clog:set-on-new-window #'on-new-window
                        :path "/inspector")
