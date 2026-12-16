cmake_language
--------------

.. versionadded:: 3.18

通过命令调用元操作。

概要
^^^^^^^^

.. parsed-literal::

  cmake_language(`CALL`_ <command> [<arg>...])
  cmake_language(`EVAL`_ CODE <code>...)
  cmake_language(`DEFER`_ <options>... CALL <command> [<arg>...])
  cmake_language(`SET_DEPENDENCY_PROVIDER`_ <command> SUPPORTED_METHODS <methods>...)
  cmake_language(`GET_MESSAGE_LOG_LEVEL`_ <out-var>)
  cmake_language(`EXIT`_ <exit-code>)
  cmake_language(`TRACE`_ <boolean> ...)
  cmake_language(`PRINT_TARGETS`_ <filter>...)
  cmake_language(`PRINT_VARIABLES`_
                 [{ ALL [<filter>...] | NAMED <vars>... }])
  cmake_language(PRINT_PROPERTIES
                 `TARGETS <PRINT_PROPERTIES-TARGETS_>`__ <targets>...
                 <options>...
                 [{ ALL [<filter>] | NAMED <properties>... }])
  cmake_language(PRINT_PROPERTIES
                 { `SOURCES <PRINT_PROPERTIES-SOURCES_>`__       <sources>... |
                   `DIRECTORIES <PRINT_PROPERTIES-DIRECTORIES_>`__   <dirs>...    |
                   `TESTS <PRINT_PROPERTIES-TESTS_>`__         <tests>...   |
                   `CACHE_ENTRIES <PRINT_PROPERTIES-CACHE_ENTRIES_>`__ <entries>... }
                 NAMED <properties>...)

引言
^^^^^^^^^^^^

此命令会对内置的 CMake 命令，或通过 :command:`macro`、 :command:`function`
命令创建的命令调用元操作。

``cmake_language`` 不会引入新的变量作用域或策略作用域。

调用命令
^^^^^^^^^^^^^^^^

.. signature::
  cmake_language(CALL <command> [<arg>...])

  以给定参数（若有）调用指定的 ``<command>``。例如，以下代码：

  .. code-block:: cmake

    set(message_command "message")
    cmake_language(CALL ${message_command} STATUS "Hello World!")

  等价于

  .. code-block:: cmake

    message(STATUS "Hello World!")

  .. note::
    为确保代码的一致性，不允许调用以下命令：

    * ``if`` / ``elseif`` / ``else`` / ``endif``
    * ``block`` / ``endblock``
    * ``while`` / ``endwhile``
    * ``foreach`` / ``endforeach``
    * ``function`` / ``endfunction``
    * ``macro`` / ``endmacro``

求值代码
^^^^^^^^^^^^^^^

.. signature::
  cmake_language(EVAL CODE <code>...)
  :target: EVAL

  将 ``<code>...`` 作为 CMake 代码求值。

  例如，以下代码：

  .. code-block:: cmake

    set(A TRUE)
    set(B TRUE)
    set(C TRUE)
    set(condition "(A AND B) OR C")

    cmake_language(EVAL CODE "
      if (${condition})
        message(STATUS TRUE)
      else()
        message(STATUS FALSE)
      endif()"
    )

  等价于

  .. code-block:: cmake

    set(A TRUE)
    set(B TRUE)
    set(C TRUE)
    set(condition "(A AND B) OR C")

    file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/eval.cmake "
      if (${condition})
        message(STATUS TRUE)
      else()
        message(STATUS FALSE)
      endif()"
    )

    include(${CMAKE_CURRENT_BINARY_DIR}/eval.cmake)

延迟调用
^^^^^^^^^^^^^^^

.. versionadded:: 3.19

.. signature::
  cmake_language(DEFER <options>... CALL <command> [<arg>...])

  安排在稍后的时间点，以给定参数（若有）调用指定的 ``<command>``。默认情况下，延迟调用的
  执行效果就如同写在当前目录 ``CMakeLists.txt`` 文件的末尾一样；区别在于，即使发生了
  :command:`return` 调用，它们也会执行。参数中的变量引用会在延迟调用被执行时才求值。

  选项如下：

  ``DIRECTORY <dir>``
    将调用安排在给定目录的末尾执行，而非当前目录。 ``<dir>`` 既可以
    引用源目录，也可以引用其对应的二进制目录。相对路径视为相对于当前源目录。

    给定目录必须是 CMake 已知的——即顶层目录，或由 :command:`add_subdirectory` 添加的
    目录。此外，给定目录必须尚未处理完毕。这意味着它可以是当前目录，或是它的某个祖先目录。

  ``ID <id>``
    为延迟调用指定一个标识。 ``<id>`` 不得为空，且不得以大写字母 ``A-Z`` 开头。只有当
    ``<id>`` 是此前某次调用通过 ``ID_VAR`` 获取 id 时自动生成的，它才允许以下划线（ ``_`` ）
    开头。

  ``ID_VAR <var>``
    指定一个变量，用于存储延迟调用的标识。如果未给出 ``ID <id>``，
    则会生成一个新的标识，且生成的 id 将以下划线（ ``_`` ）开头。

  当前已安排的延迟调用列表可以通过以下方式获取：

  .. code-block:: cmake

    cmake_language(DEFER [DIRECTORY <dir>] GET_CALL_IDS <var>)

  这会在 ``<var>`` 中存储一个由延迟调用 id 组成的
  :ref:`以分号分隔的列表 <CMake Language Lists>`。这些 id 属于调用被延迟到的目录作用域
  （即它们将被执行的作用域），该作用域可以不同于创建它们的作用域。 ``DIRECTORY`` 选项可用
  于指定要获取调用 id 的作用域。若未给出该选项，则返回当前目录作用域的调用 id。

  特定调用的详情可以从其 id 获取：

  .. code-block:: cmake

    cmake_language(DEFER [DIRECTORY <dir>] GET_CALL <id> <var>)

  这会在 ``<var>`` 中存储一个 :ref:`以分号分隔的列表 <CMake Language Lists>`，其中
  第一个元素是将要调用的命令的名称，其余元素是它尚未求值的参数（参数中包含的任何 ``;``
  字符都按字面计入，无法与多个参数区分开来）。如果多个调用以同一个 id 被安排，则获取其中的
  第一个。如果在指定的 ``DIRECTORY`` 作用域（若未给出 ``DIRECTORY`` 选项，则为当前目录
  作用域）中没有以给定 id 安排的调用，则会在变量中存储一个空字符串。

  延迟调用可以按其 id 取消：

  .. code-block:: cmake

    cmake_language(DEFER [DIRECTORY <dir>] CANCEL_CALL <id>...)

  这会取消指定 ``DIRECTORY`` 作用域（若未给出 ``DIRECTORY`` 选项，则为当前目录作用域）
  中与任一给定 id 匹配的所有延迟调用。未知的 id 会被静默忽略。

延迟调用示例
""""""""""""""""""""""

例如，以下代码：

.. code-block:: cmake

  cmake_language(DEFER CALL message "${deferred_message}")
  cmake_language(DEFER ID_VAR id CALL message "Canceled Message")
  cmake_language(DEFER CANCEL_CALL ${id})
  message("Immediate Message")
  set(deferred_message "Deferred Message")

prints

输出如下： ::

  Immediate Message
  Deferred Message

``Canceled Message`` 永远不会被打印，因为它的命令被取消了。 ``deferred_message``
变量引用直到调用点才会被求值，所以它可以在延迟调用被安排之后再设置。

如果要在安排延迟调用时立即求值变量引用，可以用 ``cmake_language(EVAL)`` 把它包裹起来。
不过要注意，参数在延迟调用中会被再次求值；若要避免这一点，可以使用方括号参数。例如：

.. code-block:: cmake

  set(deferred_message "Deferred Message 1")
  set(re_evaluated [[${deferred_message}]])
  cmake_language(EVAL CODE "
    cmake_language(DEFER CALL message [[${deferred_message}]])
    cmake_language(DEFER CALL message \"${re_evaluated}\")
  ")
  message("Immediate Message")
  set(deferred_message "Deferred Message 2")

同样输出如下： ::

  Immediate Message
  Deferred Message 1
  Deferred Message 2

.. _dependency_providers:

Dependency Providers
^^^^^^^^^^^^^^^^^^^^

.. versionadded:: 3.24

.. note:: A high-level introduction to this feature can be found in the
          :ref:`Using Dependencies Guide <dependency_providers_overview>`.

.. signature::
  cmake_language(SET_DEPENDENCY_PROVIDER <command>
                 SUPPORTED_METHODS <methods>...)

  When a call is made to :command:`find_package` or
  :command:`FetchContent_MakeAvailable`, the call may be forwarded to a
  dependency provider which then has the opportunity to fulfill the request.
  If the request is for one of the ``<methods>`` specified when the provider
  was set, CMake calls the provider's ``<command>`` with a set of
  method-specific arguments.  If the provider does not fulfill the request,
  or if the provider doesn't support the request's method, or no provider
  is set, the built-in :command:`find_package` or
  :command:`FetchContent_MakeAvailable` implementation is used to fulfill
  the request in the usual way.

  One or more of the following values can be specified for the ``<methods>``
  when setting the provider:

  ``FIND_PACKAGE``
    The provider command accepts :command:`find_package` requests.

  ``FETCHCONTENT_MAKEAVAILABLE_SERIAL``
    The provider command accepts :command:`FetchContent_MakeAvailable`
    requests.  It expects each dependency to be fed to the provider command
    one at a time, not the whole list in one go.

  Only one provider can be set at any point in time.  If a provider is already
  set when ``cmake_language(SET_DEPENDENCY_PROVIDER)`` is called, the new
  provider replaces the previously set one.  The specified ``<command>`` must
  already exist when ``cmake_language(SET_DEPENDENCY_PROVIDER)`` is called.
  As a special case, providing an empty string for the ``<command>`` and no
  ``<methods>`` will discard any previously set provider.

  The dependency provider can only be set while processing one of the files
  specified by the :variable:`CMAKE_PROJECT_TOP_LEVEL_INCLUDES` variable.
  Thus, dependency providers can only be set as part of the first call to
  :command:`project`.  Calling ``cmake_language(SET_DEPENDENCY_PROVIDER)``
  outside of that context will result in an error.

  .. versionadded:: 3.30
    The :prop_gbl:`PROPAGATE_TOP_LEVEL_INCLUDES_TO_TRY_COMPILE` global
    property can be set if the dependency provider also wants to be enabled
    in whole-project calls to :command:`try_compile`.

  .. note::
    The choice of dependency provider should always be under the user's control.
    As a convenience, a project may choose to provide a file that users can
    list in their :variable:`CMAKE_PROJECT_TOP_LEVEL_INCLUDES` variable, but
    the use of such a file should always be the user's choice.

Provider commands
"""""""""""""""""

Providers define a single ``<command>`` to accept requests.  The name of
the command should be specific to that provider, not something overly
generic that another provider might also use.  This enables users to compose
different providers in their own custom provider.  The recommended form is
``xxx_provide_dependency()``, where ``xxx`` is the provider-specific part
(e.g. ``vcpkg_provide_dependency()``, ``conan_provide_dependency()``,
``ourcompany_provide_dependency()``, and so on).

.. code-block:: cmake

  xxx_provide_dependency(<method> [<method-specific-args>...])

Because some methods expect certain variables to be set in the calling scope,
the provider command should typically be implemented as a macro rather than a
function.  This ensures it does not introduce a new variable scope.

The arguments CMake passes to the dependency provider depend on the type of
request.  The first argument is always the method, and it will only ever
be one of the ``<methods>`` that was specified when setting the provider.

``FIND_PACKAGE``
  The ``<method-specific-args>`` will be everything passed to the
  :command:`find_package` call that requested the dependency.  The first of
  these ``<method-specific-args>`` will therefore always be the name of the
  dependency.  Dependency names are case-sensitive for this method because
  :command:`find_package` treats them case-sensitively too.

  If the provider command fulfills the request, it must set the same variable
  that :command:`find_package` expects to be set.  For a dependency named
  ``depName``, the provider must set ``depName_FOUND`` to true if it fulfilled
  the request.  If the provider returns without setting this variable, CMake
  will assume the request was not fulfilled and will fall back to the
  built-in implementation.

  If the provider needs to call the built-in :command:`find_package`
  implementation as part of its processing, it can do so by including the
  ``BYPASS_PROVIDER`` keyword as one of the arguments.

``FETCHCONTENT_MAKEAVAILABLE_SERIAL``
  The ``<method-specific-args>`` will be everything passed to the
  :command:`FetchContent_Declare` call that corresponds to the requested
  dependency, with the following exceptions:

  * If ``SOURCE_DIR`` or ``BINARY_DIR`` were not part of the original
    declared arguments, they will be added with their default values.
  * If :variable:`FETCHCONTENT_TRY_FIND_PACKAGE_MODE` is set to ``NEVER``,
    any ``FIND_PACKAGE_ARGS`` will be omitted.
  * The ``OVERRIDE_FIND_PACKAGE`` keyword is always omitted.

  The first of the ``<method-specific-args>`` will always be the name of the
  dependency.  Dependency names are case-insensitive for this method because
  :module:`FetchContent` also treats them case-insensitively.

  If the provider fulfills the request, it should call
  :command:`FetchContent_SetPopulated`, passing the name of the dependency as
  the first argument.  The ``SOURCE_DIR`` and ``BINARY_DIR`` arguments to that
  command should only be given if the provider makes the dependency's source
  and build directories available in exactly the same way as the built-in
  :command:`FetchContent_MakeAvailable` command.

  If the provider returns without calling :command:`FetchContent_SetPopulated`
  for the named dependency, CMake will assume the request was not fulfilled
  and will fall back to the built-in implementation.

  Note that empty arguments may be significant for this method (e.g. an empty
  string following a ``GIT_SUBMODULES`` keyword).  Therefore, if forwarding
  these arguments on to another command, extra care must be taken to avoid such
  arguments being silently dropped.

  If ``FETCHCONTENT_SOURCE_DIR_<uppercaseDepName>`` is set, then the
  dependency provider will never see requests for the ``<depName>`` dependency
  for this method. When the user sets such a variable, they are explicitly
  overriding where to get that dependency from and are taking on the
  responsibility that their overriding version meets any requirements for that
  dependency and is compatible with whatever else in the project uses it.
  Depending on the value of :variable:`FETCHCONTENT_TRY_FIND_PACKAGE_MODE`
  and whether the ``OVERRIDE_FIND_PACKAGE`` option was given to
  :command:`FetchContent_Declare`, having
  ``FETCHCONTENT_SOURCE_DIR_<uppercaseDepName>`` set may also prevent the
  dependency provider from seeing requests for a ``find_package(depName)``
  call too.

Provider Examples
"""""""""""""""""

This first example only intercepts :command:`find_package` calls.  The
provider command runs an external tool which copies the relevant artifacts
into a provider-specific directory, if that tool knows about the dependency.
It then relies on the built-in implementation to then find those artifacts.
:command:`FetchContent_MakeAvailable` calls would not go through the provider.

.. code-block:: cmake
  :caption: mycomp_provider.cmake

  # Always ensure we have the policy settings this provider expects
  cmake_minimum_required(VERSION 3.24)

  set(MYCOMP_PROVIDER_INSTALL_DIR ${CMAKE_BINARY_DIR}/mycomp_packages
    CACHE PATH "The directory this provider installs packages to"
  )
  # Tell the built-in implementation to look in our area first, unless
  # the find_package() call uses NO_..._PATH options to exclude it
  list(APPEND CMAKE_MODULE_PATH ${MYCOMP_PROVIDER_INSTALL_DIR}/cmake)
  list(APPEND CMAKE_PREFIX_PATH ${MYCOMP_PROVIDER_INSTALL_DIR})

  macro(mycomp_provide_dependency method package_name)
    execute_process(
      COMMAND some_tool ${package_name} --installdir ${MYCOMP_PROVIDER_INSTALL_DIR}
      COMMAND_ERROR_IS_FATAL ANY
    )
  endmacro()

  cmake_language(
    SET_DEPENDENCY_PROVIDER mycomp_provide_dependency
    SUPPORTED_METHODS FIND_PACKAGE
  )

The user would then typically use the above file like so::

  cmake -DCMAKE_PROJECT_TOP_LEVEL_INCLUDES=/path/to/mycomp_provider.cmake ...

The next example demonstrates a provider that accepts both methods, but
only handles one specific dependency.  It enforces providing Google Test
using :module:`FetchContent`, but leaves all other dependencies to be
fulfilled by CMake's built-in implementation.  It accepts a few different
names, which demonstrates one way of working around projects that hard-code
an unusual or undesirable way of adding this particular dependency to the
build.  The example also demonstrates how to use the :command:`list` command
to preserve variables that may be overwritten by a call to
:command:`FetchContent_MakeAvailable`.

.. code-block:: cmake
  :caption: mycomp_provider.cmake

  cmake_minimum_required(VERSION 3.24)

  # Because we declare this very early, it will take precedence over any
  # details the project might declare later for the same thing
  include(FetchContent)
  FetchContent_Declare(
    googletest
    GIT_REPOSITORY https://github.com/google/googletest.git
    GIT_TAG        e2239ee6043f73722e7aa812a459f54a28552929 # release-1.11.0
  )

  # Both FIND_PACKAGE and FETCHCONTENT_MAKEAVAILABLE_SERIAL methods provide
  # the package or dependency name as the first method-specific argument.
  macro(mycomp_provide_dependency method dep_name)
    if("${dep_name}" MATCHES "^(gtest|googletest)$")
      # Save our current command arguments in case we are called recursively
      list(APPEND mycomp_provider_args ${method} ${dep_name})

      # This will forward to the built-in FetchContent implementation,
      # which detects a recursive call for the same thing and avoids calling
      # the provider again if dep_name is the same as the current call.
      FetchContent_MakeAvailable(googletest)

      # Restore our command arguments
      list(POP_BACK mycomp_provider_args dep_name method)

      # Tell the caller we fulfilled the request
      if("${method}" STREQUAL "FIND_PACKAGE")
        # We need to set this if we got here from a find_package() call
        # since we used a different method to fulfill the request.
        # This example assumes projects only use the gtest targets,
        # not any of the variables the FindGTest module may define.
        set(${dep_name}_FOUND TRUE)
      elseif(NOT "${dep_name}" STREQUAL "googletest")
        # We used the same method, but were given a different name to the
        # one we populated with. Tell the caller about the name it used.
        FetchContent_SetPopulated(${dep_name}
          SOURCE_DIR "${googletest_SOURCE_DIR}"
          BINARY_DIR "${googletest_BINARY_DIR}"
        )
      endif()
    endif()
  endmacro()

  cmake_language(
    SET_DEPENDENCY_PROVIDER mycomp_provide_dependency
    SUPPORTED_METHODS
      FIND_PACKAGE
      FETCHCONTENT_MAKEAVAILABLE_SERIAL
  )

The final example demonstrates how to modify arguments to a
:command:`find_package` call.  It forces all such calls to have the
``QUIET`` keyword.  It uses the ``BYPASS_PROVIDER`` keyword to prevent
calling the provider command recursively for the same dependency.

.. code-block:: cmake
  :caption: mycomp_provider.cmake

  cmake_minimum_required(VERSION 3.24)

  macro(mycomp_provide_dependency method)
    find_package(${ARGN} BYPASS_PROVIDER QUIET)
  endmacro()

  cmake_language(
    SET_DEPENDENCY_PROVIDER mycomp_provide_dependency
    SUPPORTED_METHODS FIND_PACKAGE
  )

Getting current message log level
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. versionadded:: 3.25

.. signature::
  cmake_language(GET_MESSAGE_LOG_LEVEL <output_variable>)

  Writes the current :command:`message` logging level
  into the given ``<output_variable>``.

  See :command:`message` for the possible logging levels.

  The current message logging level can be set either using the
  :cmake-option:`--log-level` command line option of the :manual:`cmake(1)`
  program or using the :variable:`CMAKE_MESSAGE_LOG_LEVEL` variable.

  If both the command line option and the variable are set, the command line
  option takes precedence. If neither are set, the default logging level
  is returned.

Terminating Scripts
^^^^^^^^^^^^^^^^^^^

.. versionadded:: 3.29

.. signature::
  cmake_language(EXIT <exit-code>)

  Terminate the current :option:`cmake -P` script and exit with ``<exit-code>``.

  This command works only in :ref:`script mode <Script Processing Mode>`.
  If used outside of that context, it will cause a fatal error.

  The ``<exit-code>`` should be non-negative.
  If ``<exit-code>`` is negative, then the behavior
  is unspecified (e.g., on Windows the error code -1
  becomes ``0xffffffff``, and on Linux it becomes 255).
  Exit codes above 255 may not be supported by the underlying
  shell or platform, and some shells may interpret values
  above 125 specially.  Therefore, it is advisable to only
  specify an ``<exit-code>`` in the range 0 to 125.

Trace Control
^^^^^^^^^^^^^

.. versionadded:: 4.2

.. signature::
  cmake_language(TRACE ON [EXPAND])
  cmake_language(TRACE OFF)
  :target:
    TRACE
    TRACE-OFF

  The TRACE subcommand controls runtime tracing of executed CMake commands and
  macros within the current process. When enabled, trace output is written
  in the same format as if CMake had been started with the
  :option:`cmake --trace` or :option:`cmake --trace-expand` command line options.

  Tracing scopes are nestable. Multiple ``TRACE ON`` calls may be active at the
  same time, and each ``TRACE OFF`` deactivates one nesting level.

  If CMake is run with :option:`cmake --trace` or :option:`cmake --trace-expand`,
  those options override and force tracing globally, regardless of
  ``cmake_language(TRACE OFF)`` calls. In such cases, the command may still
  be invoked but has no effect on the trace state.

Printing Targets
^^^^^^^^^^^^^^^^

.. versionadded:: 4.5

.. signature::
  cmake_language(PRINT_TARGETS <filter>...)

  Prints the names of all targets that currently exist, one per line,
  annotated with their types (e.g. ``EXECUTABLE``, ``STATIC_LIBRARY``,
  ``INTERFACE_LIBRARY``, ``UTILITY``).  Imported targets are additionally
  annotated with ``IMPORTED``.  :ref:`Alias Targets` are not listed; their
  aliased target is.

  The output is sorted by target name and printed as a single status message.
  Each ``<filter>`` may be one of:

  ``REGEX <regex>``
    Only list targets whose name matches the given
    :ref:`regular expression <CMake Language Regex Specification>`.
    If no target matches, a warning is issued.

  ``IGNORE_CASE``
    Match the ``REGEX`` case-insensitively.  Only valid with ``REGEX``.

  ``IMPORTED_ONLY``
    Only list :ref:`Imported Targets`.

  ``NO_IMPORTED``
    Exclude imported targets; only list targets built by this project.

  ``IMPORTED_ONLY`` and ``NO_IMPORTED`` are mutually exclusive.  When neither
  is given, both imported and non-imported targets are listed.

Printing Targets Examples
"""""""""""""""""""""""""

.. code-block:: cmake

  add_executable(app main.c)
  add_library(util STATIC util.c)
  find_package(Threads REQUIRED)  # provides imported Threads::Threads

  cmake_language(PRINT_TARGETS REGEX "^(app|util)$" NO_IMPORTED)

Gives::

  -- Printing targets...
   Non-imported targets matching REGEX '^(app|util)$' (case sensitive):
     app (EXECUTABLE)
     util (STATIC_LIBRARY)

Printing Variables
^^^^^^^^^^^^^^^^^^

.. versionadded:: 4.5

.. signature::
  cmake_language(PRINT_VARIABLES
    [{ ALL [<filter>...] | NAMED <vars>... }])

  Prints the values of variables in the current scope.  The set of
  variables to print may be specified by one of:

  ``ALL [<filter>...]`` (default)
    Enumerates every regular variable in the current scope and every
    cache entry, printing one entry per line.  Cache entries are annotated
    as ``CACHE{<name>}:<TYPE>`` (e.g.
    ``CACHE{CMAKE_INSTALL_PREFIX}:PATH = "/usr/local"``).  If a name
    corresponds to both a cache entry and a regular variable, both are printed.

    Each ``<filter>`` may be one of:

    ``NAME_REGEX <name-regex>``
      Print only variables whose name matches the given
      :ref:`regular expression <CMake Language Regex Specification>`.
    ``VALUE_REGEX <value-regex>``
      Print only variables whose value matches the given
      :ref:`regular expression <CMake Language Regex Specification>`.
    ``IGNORE_CASE``
      Lower-case both the pattern and the candidate string before matching,
      so ``NAME_REGEX`` and ``VALUE_REGEX`` match case-insensitively.

  ``NAMED <vars>...``
    Prints one ``<var> = "<value>"`` entry per line, in the order given.  Note
    that a regular variable shadows a cache entry of the same name.  A
    ``<var>`` that is not defined prints as ``<var> = <NOTFOUND>``; a variable
    set to the empty string is *defined* and prints as ``<var> = ""``.

Printing Variables Examples
"""""""""""""""""""""""""""

Printing a few specific variables:

.. code-block:: cmake

  cmake_language(
    PRINT_VARIABLES NAMED CMAKE_C_COMPILER CMAKE_MAJOR_VERSION NOT_SET
  )

Gives::

  -- Printing variables...
   Named variables:
     CMAKE_C_COMPILER = "/usr/bin/cc"
     CMAKE_MAJOR_VERSION = "4"
     NOT_SET = <NOTFOUND>

Enumerating user variables and cache entries:

.. code-block:: cmake

  set(MY_FLAG "on")
  set(MY_PATH "/some/path" CACHE FILEPATH "")
  cmake_language(PRINT_VARIABLES ALL NAME_REGEX "^MY_")

Gives::

  -- Printing variables...
   Variables in scope at '/path/to/CMakeLists.txt' matching name '^MY_' (case sensitive):
     MY_FLAG = "on"
     CACHE{MY_PATH}:FILEPATH = "/some/path"

Printing Properties
^^^^^^^^^^^^^^^^^^^

.. versionadded:: 4.5

.. signature::
  cmake_language(PRINT_PROPERTIES
    TARGETS <targets>... <options>...
   [{ ALL [<filter>] | NAMED <properties>... }])
  :target: PRINT_PROPERTIES-TARGETS

  Prints the values of properties for the specified targets.
  The set of properties to print may be specified by one of:

  ``ALL [<filter>]`` (default)
    Enumerates every property set on each named target, printing one entry
    per property.

    The optional ``<filter>`` may be one of:

    ``PROPERTY_NAME_REGEX <name-regex>``
      Print properties whose name matches the given regular expression.
    ``PROPERTY_VALUE_REGEX <value-regex>``
      Print properties whose value matches the given regular expression.

    If no property survives the regex filters for a given target, a
    ``CMake Warning`` is emitted in place of that target's block.

  ``NAMED <properties>...``
    Prints exactly the named properties on each entity, in the order given.
    A property that is not set prints as ``<NOTFOUND>``.

  The ``<options>...`` are:

  ``DEFERRED``
    Defers the print to generation time rather than running during
    configure.  Useful when the properties of interest are populated by
    later configure-time commands.  On its own it does not change which
    targets are visited - only the named targets are printed.

  ``FOLLOW_DEPENDENCIES``
    Implies ``DEFERRED``.  When set, the walk visits every target reachable
    from each named target through any linkage - ``PUBLIC``, ``INTERFACE``,
    ``PRIVATE``, and :genex:`$<LINK_ONLY:...>` - and prints the requested
    properties for each.

    .. note::
       ``FOLLOW_DEPENDENCIES`` does not turn on generator-expression
       evaluation for the property *values* this command prints.
       The only place generator expression evaluation happens is internal:
       on each visited target's link list (the effective ``LINK_LIBRARIES`` /
       ``INTERFACE_LINK_LIBRARIES``), evaluated solely to identify which
       dependencies are reachable.  Every printed property value,
       including the link-list properties themselves, is emitted exactly
       as stored, with generator expressions intact and unsubstituted.
       This matches the behavior of :command:`get_target_property`.

.. signature::
  cmake_language(PRINT_PROPERTIES SOURCES <sources>... NAMED <properties>...)
  cmake_language(PRINT_PROPERTIES DIRECTORIES <dirs>... NAMED <properties>...)
  cmake_language(PRINT_PROPERTIES TESTS <tests>... NAMED <properties>...)
  cmake_language(PRINT_PROPERTIES CACHE_ENTRIES <entries>... NAMED <properties>...)
  :target:
    PRINT_PROPERTIES-SOURCES
    PRINT_PROPERTIES-DIRECTORIES
    PRINT_PROPERTIES-TESTS
    PRINT_PROPERTIES-CACHE_ENTRIES

  Prints the values of properties for the specified source files, directories,
  tests, or cache entries.  Exactly one scope keyword must be specified.
  The set of properties to print must be specified by:

  ``NAMED <properties>...``
    Prints exactly the named properties on each entity, in the order given.
    A property that is not set prints as ``<NOTFOUND>``.

Printing Properties Examples
""""""""""""""""""""""""""""

Printing the ``LOCATION`` and ``INTERFACE_INCLUDE_DIRECTORIES`` properties for
both targets ``foo`` and ``bar``:

.. code-block:: cmake

  cmake_language(
    PRINT_PROPERTIES
    TARGETS foo bar
    NAMED LOCATION INTERFACE_INCLUDE_DIRECTORIES
  )

Gives::

  -- Printing properties...
   Properties for TARGET foo:
     foo.LOCATION = "/usr/lib/libfoo.so"
     foo.INTERFACE_INCLUDE_DIRECTORIES = "/usr/include;/usr/include/foo"
   Properties for TARGET bar:
     bar.LOCATION = "/usr/lib/libbar.so"
     bar.INTERFACE_INCLUDE_DIRECTORIES = "/usr/include;/usr/include/bar"

Printing all properties on a target, filtered to a couple of names:

.. code-block:: cmake

  add_library(my_lib src.cpp)

  cmake_language(
    PRINT_PROPERTIES
    TARGETS my_lib
    ALL
    PROPERTY_NAME_REGEX "AUTOMOC"
    PROPERTY_VALUE_REGEX "(ON|OFF)"
  )

Gives::

  -- Printing properties...
   All properties for TARGET my_lib matching name 'AUTOMOC' and value '(ON|OFF)':
     my_lib.AUTOMOC_COMPILER_PREDEFINES = "ON"
     my_lib.AUTOMOC_PATH_PREFIX = "OFF"

Deferring the print of one target's properties to generation time, without
visiting any dependencies:

.. code-block:: cmake

  add_executable(myexe main.c)

  cmake_language(
    PRINT_PROPERTIES
    TARGETS myexe
    DEFERRED
    NAMED SOURCES
  )

Gives::

  -- Printing properties...
   Properties for TARGET myexe:
     myexe.SOURCES = "main.c"

Printing a property on a target and every reachable dependency:

.. code-block:: cmake

  add_library(leaflib STATIC src.c)
  set_target_properties(leaflib PROPERTIES MY_PROP "leaf")

  add_library(mylib STATIC src.c)
  target_link_libraries(mylib PRIVATE leaflib)
  set_target_properties(mylib PROPERTIES MY_PROP "mylib")

  cmake_language(
    PRINT_PROPERTIES
    TARGETS mylib
    FOLLOW_DEPENDENCIES
    NAMED MY_PROP
  )

Gives::

  -- Printing properties...
   Properties for TARGET mylib (and all reachable):
     mylib.MY_PROP = "mylib"
     leaflib.MY_PROP = "leaf"
