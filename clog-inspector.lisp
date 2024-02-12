;;;; clog-inspector.lisp
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-inspector)

(defvar *object* nil)

(defun activate-view (pane ids active-id)
  (dolist (id ids)
    (setf (clog:hiddenp (clog:attach-as-child pane id)) t))
  (format t "Activating view: ~a~%" active-id)
  (setf (clog:hiddenp (clog:attach-as-child pane active-id)) nil))

(defun create-inspector-tabs (pane views ids)
  (let ((view-titles (mapcar #'views:title views))
        (tabs (clog:create-div pane :class "inspector-tabs")))
    (loop for tab-text in view-titles
          for id in ids
          do (let ((tab (clog:create-button tabs
                                            :content tab-text
                                            :class "inspector-tab")))
               (format t "Tab ~a activates view ~a~%" tab-text id)
               (clog:set-on-click tab #'(lambda (obj)
                                          (declare (ignore obj))
                                          (format t "Click on ~a~%" tab-text)
                                          (activate-view pane ids id)))))))

(defun create-inspector-pane (body views)
  (let* ((sorted-views (sort (copy-list views) #'< :key #'views:priority))
         (pane (clog:create-div body :class "inspector-pane"))
         (ids (mapcar #'(lambda (x) (declare (ignore x)) (gensym "view"))
                      sorted-views))
         (tabs (create-inspector-tabs pane sorted-views ids))
         (main (clog:create-div pane :class "inspector-main")))
    (loop for view in sorted-views
          for id in ids
          do (let ((view-element (clog:create-div main :html-id id)))
               (setf (clog:inner-html view-element) (views:html view))
               (setf (clog:hiddenp view-element) (not (equal id (first ids))))))))

(defun on-new-window (body)
  (let ((html-document (clog:html-document body)))
    (setf (clog:title html-document) "Inspector"))
  (create-inspector-pane body (views:all-views *object*)))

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
