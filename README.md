# clog-moldable-inspector

A [moldable](https://moldabledevelopment.com/) Common Lisp object inspector based on [CLOG](https://github.com/rabbibotton/clog). The inspector is thus shown in a Web browser.

*Warning:* this package is in an early stage of development. I use it a lot, but it's quite basic for now and many details are likely to change in the future.

## Dependencies

You can install `clog-moldable-inspector` from [Ultralisp](http://ultralisp.org/). If you prefer a more manual installation, here is the list of dependencies:

 - [clog](https://github.com/rabbibotton/clog/), which you can install via Quicklisp or by any other means you may prefer.
  - [clog-ace](https://github.com/rabbibotton/clog/), which you should get directly from GitHub because the inspector depends on recent additions to it.
 - [html-inspector-views](https://codeberg.org/khinsen/html-inspector-views), which defines the (small) infrastructure for defining views and also most of the views used by the inspector. Separate systems and packages for view definitions avoid making clog-moldable-inspector and thus clog dependencies of every piece of code that implements custom views.


## Usage

```
(asdf:load-system :clog-moldable-inspector)
(clog-moldable-inspector:clog-inspect :object 42)
```

You can replace `42` by any Lisp object of course. That's the point of an inspector.

A good first exploration is inspecting a pathname corresponding to a directory on your computer:
```
(clog-moldable-inspector:clog-inspect
   :object (merge-pathnames #p"common-lisp/clog-moldable-inspector/"
                            (user-homedir-pathname)))
```

Then click on a filename:

<img src="screenshot-2.png" height="600" />

The inspector acts a bit like a file manager, showing directories and file contents. It does this via specific *views* that are defined on objects of class `pathname`. You can add such views yourself, for your own objects or for any other objects you care about. The basic idea of moldable development is to create context-specific views for your objects as early as possible in the development cycle.

The following screenshot shows where you can click to continue the inspection of an object:

<img src="screenshot-1.png" height="600" />

Finally, a few conviences. You can do
```
(clog-moldable-inspector:clog-inspect)
```
without any argument to inspect the current state of your Common Lisp image, for browsing systems and packages. There are also a few convenient shorthands for this:
```
(clog-moldable-inspector:clog-inspect-system :clog)
(clog-moldable-inspector:clog-inspect-package :cl)
(clog-moldable-inspector:clog-inspect-class 'clog:clog-element)
```
`clog-inspect-package` with no argument inspects `*package*`.

If [Quicklisp](https://www.quicklisp.org/) has been loaded into your image before clog-moldable-inspector, you browse the releases and systems of your Quicklisp distributions via
```
(clog-moldable-inspector:clog-inspect html-inspector-views:*quicklisp*)
```

## Examples of view definitions

[html-inspector-views](https://codeberg.org/khinsen/html-inspector-views) contains many views for data types from the Common Lisp standard (lists, vectors, hash tables, pathnames, systems, packages, etc.).

My [malleable-message-manager](https://codeberg.org/khinsen/malleable-message-manager) has views for various Mastodon data types in the file [inspector-views.lisp](https://codeberg.org/khinsen/malleable-message-manager/src/branch/main/inspector-views.lisp).

## License

GPL 3.0

## Acknowledgment

This inspector is heavily influenced by the moldable inspector in [Glamorous Toolkit](https://gtoolkit.com/).
