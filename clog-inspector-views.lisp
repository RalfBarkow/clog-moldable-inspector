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
;; File content view for text files
;;

(defun ace-view (parent object ace-mode)
  (let ((ace-element (clog-ace:create-clog-ace-element parent)))
    (clog:set-geometry ace-element
                       :width (- (clog:client-width parent) 5)
                       :height (- (clog:client-height parent) 5))
    (clog-ace:resize ace-element)
    (setf (clog-ace:text-value ace-element)
          (alexandria:read-file-into-string object))
    (setf (clog-ace:mode ace-element) (str:concat "ace/mode/" ace-mode))
    (setf (clog-ace:read-only-p ace-element) t)))

(defmethod text-view (pathname ace-mode)
  (make-instance 'view
                 :title "Text"
                 :priority 1
                 :create-fn #'(lambda (parent)
                                (ace-view parent pathname ace-mode))))

(defmethod hvs:file-content ((type (eql :lisp)) pathname)
  (text-view pathname "lisp"))

(defmethod hvs:file-content ((type (eql :asd)) pathname)
  (text-view pathname "lisp"))

(defmethod hvs:file-content ((type (eql :md)) pathname)
  (text-view pathname "markdown"))

