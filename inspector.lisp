;;;; Moldable inspector based on CLOG
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-moldable-inspector)

;;
;; Define the mouse click actions for the object references
;; embedded in a DOM element.
;;

(defun set-object-references (element references object)
  (let* ((current-pane (-> element
                           clog:parent-element
                           clog:parent-element))
         (parent-of-current-pane (-> current-pane clog:parent-element)))
    (dolist (ref references)
      (let ((target (cdr ref))
            (ref-element (clog:attach-as-child element (car ref)))
            (ref-type (first (str:split "-" (car ref)))))
        (cond ((string= ref-type "inspect")
               (clog:set-on-mouse-click ref-element
                #'(lambda (obj event)
                    (declare (ignore obj))
                    (unless (getf event :shift-key)
                      (dolist (pane (following-siblings current-pane))
                        (clog:destroy pane)))
                    (create-inspector-pane parent-of-current-pane target))))
              ((string= ref-type "action")
               (clog:set-on-mouse-click ref-element
                #'(lambda (obj event)
                    (declare (ignore obj))
                    (if (getf event :alt-key)
                        (progn
                          (unless (getf event :shift-key)
                            (dolist (pane (following-siblings current-pane))
                              (clog:destroy pane)))
                          (create-inspector-pane parent-of-current-pane target))
                        (when (hv:eval-thunk target)
                          (refresh-pane current-pane object)))))))))))

;;
;; Construct the HTML/DOM representation of the inspector
;;

(defun children (element)
  (loop for child = (clog:first-child element) then (clog:next-sibling child)
        until (string= (clog:html-id child) "undefined")
        collect child))

(defun following-siblings (element)
  (loop for sibling = (clog:next-sibling element) then (clog:next-sibling sibling)
        until (string= (clog:html-id sibling) "undefined")
        collect sibling))

(defun activate-tab (tabs active-id)
  (dolist (child (children tabs))
    (if (string= (clog:html-id child) active-id)
        (clog:add-class child "active")
        (clog:remove-class child "active"))))

(defun activate-view (pane ids active-id active-view)
  (dolist (id ids)
    (setf (clog:hiddenp (clog:attach-as-child pane id))
          (not (string= id active-id))))
  (let ((view-element (clog:attach-as-child pane active-id)))
    (unless (children view-element)
      (create-view-element view-element active-view))))

(defun maximize-pane (current-pane)
  (let ((panes (-> current-pane clog:parent-element children)))
    (dolist (pane panes)
      (setf (clog:hiddenp pane)
            (not (string= (clog:html-id pane) (clog:html-id current-pane))))))
  (clog:remove-class current-pane "inspector-pane")
  (clog:add-class current-pane "inspector-pane-maximized"))

(defun minimize-pane (current-pane)
  (let ((panes (-> current-pane clog:parent-element children)))
    (dolist (pane panes)
      (setf (clog:hiddenp pane) nil)))
  (clog:remove-class current-pane "inspector-pane-maximized")
  (clog:add-class current-pane "inspector-pane"))

(defun create-title-bar (pane object)
  (let ((bar (clog:create-div pane :class "inspector-title-bar"))
        (tb-view (hv:title-bar object))
        (ab-view (hv:title-bar-action-buttons object)))
    (let ((title (clog:create-span bar :class "inspector-title")))
      (setf (clog:inner-html title) (hv:view-html tb-view))
      (set-object-references title (hv:view-references tb-view) object))
    (clog:create-span bar :class "inspector-title-bar-separator")
    (let ((action (clog:create-span bar
                                    :class "inspector-title-bar-action-buttons")))
      (setf (clog:inner-html action) (hv:view-html ab-view))
      (set-object-references action (hv:view-references ab-view) object))
    (let ((reload (clog:create-button bar :class "inspector-button"
                                          :content *icon-refresh*)))
      (clog:set-on-click reload #'(lambda (obj)
                                    (declare (ignore obj))
                                    (refresh-pane pane object))))
    (let ((maximize (clog:create-button bar :class "inspector-button inspector-maximize-button"
                                            :content *icon-maximize*)))
      (clog:set-on-click maximize #'(lambda (obj)
                                      (declare (ignore obj))
                                      (maximize-pane pane))))
    (let ((minimize (clog:create-button bar :class "inspector-button inspector-minimize-button"
                                            :content *icon-minimize*)))
      (clog:set-on-click minimize #'(lambda (obj)
                                      (declare (ignore obj))
                                      (minimize-pane pane))))
    (let ((close (clog:create-button bar :class "inspector-button"
                                         :content *icon-close*)))
      (clog:set-on-click close #'(lambda (obj)
                                   (declare (ignore obj))
                                   (clog:destroy pane))))
    (clog:set-on-mouse-click bar
      #'(lambda (obj event)
          (declare (ignore obj))
          (when (getf event :alt-key)
            (unless (getf event :shift-key)
              (dolist (other-pane (following-siblings pane))
                (clog:destroy other-pane)))
            (create-inspector-pane (-> pane clog:parent-element) tb-view))))
    bar))

(defun create-inspector-tabs (pane views ids)
  (let ((view-titles (mapcar #'hv:view-title views))
        (tabs (clog:create-div pane :class "inspector-tabs")))
    (loop for tab-text in view-titles
          for id in ids
          for view in views
          do (let* ((id-in-closure id)
                    (view-in-closure view)
                    (tab-id (symbol-name (gensym "tab")))
                    (tab (clog:create-button tabs
                                            :content tab-text
                                            :html-id tab-id)))
               (clog:set-on-mouse-click tab
                 #'(lambda (obj event)
                     (declare (ignore obj))
                     (if (getf event :alt-key)
                         (progn
                           (unless (getf event :shift-key)
                             (dolist (other-pane (following-siblings pane))
                               (clog:destroy other-pane)))
                           (create-inspector-pane (-> pane clog:parent-element)
                                                  view-in-closure))
                         (progn
                           (activate-tab tabs tab-id)
                           (activate-view pane ids id-in-closure
                                          view-in-closure)))))))
    tabs))

(defun create-inspector-pane (parent object)
  (let ((pane (clog:create-div parent :class "inspector-pane")))
    (create-pane-contents pane object 0)))

(defun refresh-pane (pane object)
  (let ((active 0))
    (destructuring-bind (title-bar tab-bar body) (children pane)
      (declare (ignore title-bar) (ignore body))
      (loop for tab in (children tab-bar)
            and i from 0
            when (string= (clog:css-class-name tab) "active")
            do (setf active i)))
    (dolist (element (children pane))
      (clog:destroy element))
    (create-pane-contents pane object active)))

(defun create-pane-contents (pane object active)
  (let* ((views (hv:all-views object))
         (ids (mapcar #'(lambda (x) (declare (ignore x)) (gensym "view"))
                      views))
         (title-bar (create-title-bar pane object))
         (tab-bar (create-inspector-tabs pane views ids))
         (body (clog:create-div pane :class "inspector-body"))
         (parent (clog:parent-element pane))
         (height (- (clog:height pane)
                    (clog:offset-height title-bar)
                    (clog:offset-height tab-bar))))
    (dolist (id ids)
      (let ((view-element (clog:create-div body
                                           :html-id id
                                           :class "inspector-view")))
               ;; The 10 pixels account for the padding for
               ;; inspector-view in the CSS. There doesn't seem
               ;; to be a way to retrieve this value via CLOG.
               (setf (clog:height view-element) (- height 10))))
    (activate-tab tab-bar (clog:html-id (nth active (children tab-bar))))
    (activate-view pane ids (nth active ids) (nth active views))
    (setf (clog:scroll-left parent)
          (- (clog:scroll-width parent) (clog:client-width parent)))))

;;
;; CSS
;;

(defparameter *css*
"
.inspector {
  display: flex;
  justify-content: start;
  Height: 99vh;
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
.inspector-pane .inspector-minimize-button {
  display: none;
}
.inspector-pane .inspector-maximize-button {
  display: inline;
}
.inspector-pane-maximized {
  width: 100%;
  height: 100%;
  margin: 0px 10px;
  border: 1px solid #ccc;
  box-sizing:border-box;
}
.inspector-pane-maximized .inspector-minimize-button {
  display: inline;
}
.inspector-pane-maximized .inspector-maximize-button {
  display: none;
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
.inspector-title-bar .inspector-title {
  overflow-x: hidden;
  flex-shrink: 5;
}
.inspector-title-bar .inspector-title-bar-separator {
  margin-left: auto;
}
.inspector-title-bar .inspector-button {
  background-color: inherit;
  flex-shrink: 0;
  float: right;
  border: none;
  outline: none;
  cursor: pointer;
  padding: 0px 5px;
}
.inspector-title-bar .inspector-action {
  flex-shrink: 0;
  float: right;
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
.inspector-title-bar-action-buttons {
  padding: 0px 5px;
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
}
.inspector-inspect {
  background-color: inherit;
  border: none;
  outline: none;
  cursor: pointer;
}
.inspector-inspect:hover {
  background-color: #ddd;
}
.inspector-table {
  white-space: nowrap;
}
.inspector-table th {
  text-align: left;
  color: #aaa;
  padding: 0 5px;
}
.inspector-table td {
  padding: 0 5px;
}
.inspector-tree li {
  display: block;
}
.inspector-text {
  text-wrap: wrap;
  word-wrap: normal;
  white-space: pre;
}
.inspector-playground button {
  padding: 5px;
  margin: 10px 0px;
}
")

;;
;; SVG buttons
;;

(defvar *svg-directory* (asdf:system-relative-pathname :clog-moldable-inspector "svg/"))

(defun load-svg-icon (filename)
  (-> filename
      (merge-pathnames *svg-directory*)
      alexandria:read-file-into-string))

(defparameter *icon-close* (load-svg-icon "icon-close.svg"))
(defparameter *icon-maximize* (load-svg-icon "icon-maximize.svg"))
(defparameter *icon-minimize* (load-svg-icon "icon-minimize.svg"))
(defparameter *icon-refresh* (load-svg-icon "icon-refresh.svg"))

;;
;; Open an inpector in a new browser tab or window.
;; The details of how this is done depends on how clog-inspect is called,
;; in particular if it's called from a CLOG application or not. One
;; strategy is assigning the object to *object* and then
;; opening the inspector URL in a browser. The browser connecting
;; to the Lisp process causes on-new-inspector to be called, which
;; reads *object*. This should be OK for the typical interactive
;; use case, but if you call clog-inspect in a loop, you will probably
;; get a mess.
;;

(defvar *object* nil)

(defun on-new-inspector (body &key (object *object*))
 (let ((sb (clog:create-style-block (clog:connection-body body))))
   (setf (clog:text sb) *css*))
 (when (typep body 'clog:clog-body)
   (let ((html-document (clog:html-document body)))
     (setf (clog:title html-document) "Inspector")))
 (let ((inspector (clog:create-div body :class "inspector")))
   (create-inspector-pane inspector object)))

(defun clog-inspect (&key (object hvs:*image*)
                          (clog-obj clog-user:*body*)
                          (use-popup t)
                          (base-url "/inspector"))
 "If CLOG is not running, CLOG is started. If CLOG-OBJ is nil, BASE-URL is
installed as the path for inspector windows. If CLOG-OBJ is set and USE-POPUP
is T, then a popup window will be generated parented to CLOG-OBJ. If USE-POPUP
is NIL, CLOG-OBJ is assumed to be the parent of the inspector."
 (unless (clog:is-running-p)
   (clog:initialize nil)
   (clog:enable-clog-popup))
 (unless clog-obj
   (clog:set-on-new-window #'on-new-inspector
                           :path base-url))
 (setf clog-obj (if clog-obj
                    (if use-popup
                        (clog:open-clog-popup clog-obj)
                        clog-obj)))
 (if clog-obj
     (when (clog:validp clog-obj)
       (on-new-inspector clog-obj :object object))
     (progn
       (setf *object* object)
       (clog:open-browser
         :url (format nil "http://127.0.0.1:~A/inspector" clog:*clog-port*)))))

;; Shorthands for convenience

(defun clog-inspect-package (&optional string-or-symbol)
 (if string-or-symbol
     (clog-inspect :object (find-package string-or-symbol))
     (clog-inspect :object *package*)))

(defun clog-inspect-system (string-or-symbol)
 (clog-inspect :object (asdf:find-system string-or-symbol)))

(defun clog-inspect-class (string-or-symbol)
 (clog-inspect :object (find-class string-or-symbol)))
