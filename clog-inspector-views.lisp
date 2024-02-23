;;;; Views for the CLOG inspector
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-inspector)

;;
;; View class
;;

(defclass view ()
  ((title :accessor title :initarg :title)
   (priority :accessor priority :initarg :priority)
   (create-fn :reader create-fn)))

(defmethod title ((view views:html-view))
  (views:title view))

(defmethod priority ((view views:html-view))
  (views:priority view))

;;
;; List of view functions
;;

(defvar *view-functions* '())

;;
;; Retrieve all views for an object
;;

(defun all-views (object)
  (concatenate 'list
   (remove-if-not (lambda (x) x)
                  (mapcar (lambda (f) (funcall f object)) *view-functions*))
   (views:all-views object)))

;;
;; Create a view element in the DOM
;;

(defgeneric create-view-element (parent view html-id height hiddenp))

(defmethod create-view-element (parent (view view) html-id height hiddenp)
  (funcall (create-fn view) parent html-id height hiddenp))

(defmethod create-view-element (parent (view views:html-view) html-id height hiddenp)
  (let ((view-element (clog:create-div parent :html-id html-id :class "inspector-view")))
    (setf (clog:hiddenp view-element) hiddenp)
    ;; The 10 pixels account for the padding for inspector-view in the CSS.
    ;; There doesn't see to be a way to retrieve this value via CLOG.
    (setf (clog:height view-element) height)
    (setf (clog:inner-html view-element) (views:html view))
    (set-object-references view-element (views:references view))))

;;
;; File contents view
;;

;; (defgeneric contents (object)
;;   (:method ((object t)) nil))
