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
   (create-fn :reader create-fn :initarg :create-fn)))

(defmethod title ((view hv:html-view))
  (hv:title view))

(defmethod priority ((view hv:html-view))
  (hv:priority view))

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
   (hv:all-views object)))

;;
;; Create a view element in the DOM
;;

(defgeneric create-view-element (parent view))

(defmethod create-view-element (parent (view view))
  (funcall (create-fn view) parent))

(defmethod create-view-element (parent (view hv:html-view))
  (setf (clog:inner-html parent) (hv:html view))
  (set-object-references parent (hv:references view)))

;;
;; File contents view
;;

(hv:defview content
  :documentation "Show the content of a file")

(defvar *ace-modes*
  '(("lisp" . "lisp")
    ("asd" . "lisp")
    ("md" . "markdown")))

(defun file-content-view (parent object)
  (let ((ace-element (clog-ace:create-clog-ace-element parent)))
    (clog:set-geometry ace-element
                       :width (- (clog:client-width parent) 5)
                       :height (- (clog:client-height parent) 5))
    (clog-ace:resize ace-element)
    (setf (clog-ace:text-value ace-element)
          (alexandria:read-file-into-string object))
    (let ((mode (-> object pathname-type str:downcase (assoc *ace-modes* :test #'equalp) cdr)))
      (when mode
        (setf (clog-ace:mode ace-element) (str:concat "ace/mode/" mode))))
    (setf (clog-ace:read-only-p ace-element) t)))

(defmethod content ((object pathname))
  (when (pathname-name object)   ; test for file
    (make-instance 'view
                   :title "Content"
                   :priority 1
                   :create-fn #'(lambda (parent)
                                  (file-content-view parent object)))))
